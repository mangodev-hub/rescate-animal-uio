import { ConflictError, ForbiddenError, NotFoundError, ValidationError } from "../../../domain/errors";
import {
  CONDITIONS,
  cleanText,
  isCondition,
  isSeverity,
  maxSeverity,
  parseLatitude,
  parseLongitude,
  type Report,
  type VerificationStatus,
} from "../../../domain/report";
import { FINAL_STATUSES } from "../../../domain/reportLifecycle";
import { generateTrackingCode } from "../../../domain/trackingCode";
import type { GeocodingPort } from "../../ports/GeocodingPort";
import type { PhotoUpload, PhotoUploadRepositoryPort } from "../../ports/PhotoPorts";
import type { ParentCaseUpdate, ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

export interface CreateReportInput {
  photoUrl: unknown;
  continuedAnyway?: unknown;
  description?: unknown;
  latitude?: unknown;
  longitude?: unknown;
  sector?: unknown;
  severity?: unknown;
  conditions?: unknown;
  parentReportId?: unknown;
  /** Usuario de la sesión (registrado o anónimo); `null` sin sesión (RF02). */
  userId: string | null;
  /** Misma clave con la que se subió la foto ('user:<uuid>' o 'ip:<hash>'). */
  uploaderKey: string;
}

export interface CreateReportResult {
  message: string;
  trackingCode: string;
  linkedToTrackingCode: string | null;
  report: Report;
  /** `true` si la petición repetía un envío ya hecho (doble toque, reintento por red). */
  alreadySubmitted: boolean;
}

const MAX_CODE_ATTEMPTS = 5;
const PHOTO_EXPIRED = "La foto no es válida o expiró. Vuelve a adjuntarla desde el reporte.";
const IN_PROGRESS = "Tu reporte ya se está enviando. Espera un momento.";

/**
 * RF02–RF07: registra el reporte (anónimo o con sesión), con verificación IA (RF03),
 * ubicación y sector (RF04), gravedad y condiciones (RF05), asociación a un caso
 * existente (RF06) y código de seguimiento único (RF07).
 *
 * Idempotente por foto: cada foto subida genera como máximo un reporte. Si llega el
 * mismo envío dos veces, la segunda petición recibe el reporte ya creado.
 */
export class CreateReport {
  constructor(
    private readonly reports: ReportRepositoryPort,
    private readonly uploads: PhotoUploadRepositoryPort,
    private readonly geocoding: GeocodingPort,
    private readonly generateCode: () => string = generateTrackingCode,
    private readonly now: () => Date = () => new Date(),
  ) {}

  async execute(input: CreateReportInput): Promise<CreateReportResult> {
    if (!input.photoUrl || typeof input.photoUrl !== "string") {
      throw new ValidationError("La fotografía es obligatoria.");
    }
    const upload = await this.uploads.findByUrl(input.photoUrl);
    if (!upload) throw new ValidationError(PHOTO_EXPIRED);
    if (!this.belongsToRequester(upload, input)) {
      throw new ForbiddenError("Esta foto se subió desde otra sesión. Vuelve a adjuntarla.");
    }
    if (upload.reportId) return this.replay(upload.reportId);
    if (upload.consumedAt) throw new ConflictError(IN_PROGRESS);
    if (upload.expiresAt <= this.now()) throw new ValidationError(PHOTO_EXPIRED);

    // RF05: la gravedad es obligatoria; las condiciones, opcionales.
    if (!isSeverity(input.severity)) {
      throw new ValidationError("Indica cómo se ve el animal: Estable, Necesita ayuda o Urgente.");
    }
    const severity = input.severity;
    let conditions: string[] = [];
    if (input.conditions !== undefined && input.conditions !== null) {
      if (!Array.isArray(input.conditions) || !input.conditions.every(isCondition)) {
        throw new ValidationError(
          "Condición no válida. Usa: Herido, Atropellado, Sin comida o Atrapado.",
        );
      }
      conditions = CONDITIONS.filter((c) => (input.conditions as string[]).includes(c));
    }

    // RF03: el estado de verificación lo decide el servidor con su propia detección IA.
    const verificationStatus: VerificationStatus =
      upload.isAnimalDetected && input.continuedAnyway !== true ? "VERIFICADO" : "POR_VERIFICAR";

    // RF04: si llegan coordenadas sin sector, se resuelve con el puerto de geocodificación.
    const latitude = parseLatitude(input.latitude);
    const longitude = parseLongitude(input.longitude);
    let sector = cleanText(input.sector, 200);
    if (latitude !== null && longitude !== null && !sector) {
      try {
        sector = (await this.geocoding.reverseGeocode(latitude, longitude)).sector;
      } catch {
        sector = "Quito";
      }
    }

    // RF06: «Sí, es el mismo» asocia el reporte al caso principal.
    let parent: Report | null = null;
    if (input.parentReportId) {
      const target = await this.reports.findById(String(input.parentReportId));
      if (!target) {
        throw new NotFoundError("El caso con el que intentas asociar tu reporte ya no existe.");
      }
      parent = target.parentReportId
        ? ((await this.reports.findById(target.parentReportId)) ?? target)
        : target;
      if (FINAL_STATUSES.includes(parent.status) || parent.verificationStatus === "DESCARTADO") {
        throw new ConflictError(
          "El caso con el que intentas asociar tu reporte ya fue cerrado o descartado. Envíalo como un caso nuevo.",
        );
      }
    }
    const parentUpdate: ParentCaseUpdate | undefined = parent
      ? {
          id: parent.id,
          // El caso principal hereda la gravedad más alta y las condiciones nuevas.
          severity: maxSeverity(parent.severity, severity),
          conditions: [...new Set([...parent.conditions, ...conditions])],
        }
      : undefined;

    // Solo una petición puede usar la foto, aunque lleguen dos a la vez.
    const claimed = await this.uploads.claim(input.photoUrl, this.now());
    if (!claimed) {
      const current = await this.uploads.findByUrl(input.photoUrl);
      if (current?.reportId) return this.replay(current.reportId);
      throw current?.consumedAt ? new ConflictError(IN_PROGRESS) : new ValidationError(PHOTO_EXPIRED);
    }

    let report: Report;
    try {
      report = await this.reports.create(
        {
          trackingCode: await this.uniqueTrackingCode(),
          photoUrl: input.photoUrl,
          isAnimalDetected: claimed.isAnimalDetected,
          confidenceScore: Number(claimed.confidence ?? 1.0),
          detectedLabel: claimed.detectedLabel || "animal",
          verificationStatus,
          description: cleanText(input.description, 1000) ?? "Reporte rápido",
          status: "REPORTADO",
          userId: input.userId,
          latitude,
          longitude,
          sector,
          severity,
          conditions,
          parentReportId: parent?.id ?? null,
        },
        parentUpdate,
      );
    } catch (error) {
      await this.uploads.release(input.photoUrl);
      throw error;
    }
    await this.uploads.attachReport(input.photoUrl, report.id);

    return {
      message: parent
        ? `Tu reporte se unió al caso ${parent.trackingCode}. ¡Gracias por sumar información!`
        : verificationStatus === "POR_VERIFICAR"
          ? "Reporte guardado con la marca «por verificar» para revisión de un rescatista."
          : "Reporte enviado. Los rescatistas cercanos ya pueden verlo.",
      trackingCode: report.trackingCode,
      linkedToTrackingCode: parent?.trackingCode ?? null,
      report,
      alreadySubmitted: false,
    };
  }

  private belongsToRequester(upload: PhotoUpload, input: CreateReportInput): boolean {
    if (upload.uploaderKey === input.uploaderKey) return true;
    return upload.uploaderId !== null && upload.uploaderId === input.userId;
  }

  /** Respuesta para un envío repetido: el mismo reporte, sin crear otro. */
  private async replay(reportId: string): Promise<CreateReportResult> {
    const report = await this.reports.findById(reportId);
    if (!report) throw new ConflictError(IN_PROGRESS);
    const parent = report.parentReportId ? await this.reports.findById(report.parentReportId) : null;
    return {
      message: "Este reporte ya se había enviado. Aquí tienes su código de seguimiento.",
      trackingCode: report.trackingCode,
      linkedToTrackingCode: parent?.trackingCode ?? null,
      report,
      alreadySubmitted: true,
    };
  }

  /** RF07: código alfanumérico único e irrepetible. */
  private async uniqueTrackingCode(): Promise<string> {
    for (let attempt = 0; attempt < MAX_CODE_ATTEMPTS; attempt++) {
      const code = this.generateCode();
      if (!(await this.reports.trackingCodeExists(code))) return code;
    }
    throw new Error("No se pudo generar un código de seguimiento único.");
  }
}
