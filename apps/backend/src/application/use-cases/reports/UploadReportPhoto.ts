import { RateLimitedError, ValidationError } from "../../../domain/errors";
import { MAX_PHOTO_BYTES, MIME_BY_IMAGE_TYPE, detectImageType } from "../../../domain/photo";
import type { AnimalDetectionPort } from "../../ports/AnimalDetectionPort";
import type { PhotoStoragePort, PhotoUploadRepositoryPort } from "../../ports/PhotoPorts";

export interface UploadReportPhotoInput {
  content: Buffer;
  mimeType: string;
  originalName: string;
  /** 'user:<uuid>' con sesión (normal o anónima) o 'ip:<hash>' sin sesión. */
  uploaderKey: string;
  uploaderId: string | null;
}

export interface UploadReportPhotoResult {
  photoUrl: string;
  isAnimalDetected: boolean;
  confidence: number;
  detectedLabel: string;
  warning: string | null;
  /** Hasta cuándo se puede usar la foto para crear el reporte. */
  expiresAt: Date;
}

/** Reglas para controlar subidas repetidas («Cambiar foto» muchas veces, bots…). */
export interface UploadPolicy {
  /** Minutos que la foto espera a ser usada antes de borrarse. */
  ttlMinutes: number;
  /** Fotos sin reporte que una misma persona puede tener en la última hora. */
  maxPendingPerHour: number;
}

export const DEFAULT_UPLOAD_POLICY: UploadPolicy = { ttlMinutes: 120, maxPendingPerHour: 10 };

/**
 * RF02 + RF03: guarda la foto del reporte y verifica con IA si contiene un animal.
 * Si no lo detecta, devuelve una advertencia para ofrecer «Cambiar foto» o
 * «Continuar de todos modos».
 */
export class UploadReportPhoto {
  constructor(
    private readonly detector: AnimalDetectionPort,
    private readonly storage: PhotoStoragePort,
    private readonly uploads: PhotoUploadRepositoryPort,
    private readonly policy: UploadPolicy = DEFAULT_UPLOAD_POLICY,
    private readonly now: () => Date = () => new Date(),
  ) {}

  async execute(input: UploadReportPhotoInput): Promise<UploadReportPhotoResult> {
    // RF02: se valida el contenido real; un video renombrado a .jpg no pasa.
    const type = detectImageType(input.content);
    if (!type) {
      throw new ValidationError("Tipo de archivo no permitido. Solo se permiten imágenes JPEG y PNG.");
    }
    if (input.content.length > MAX_PHOTO_BYTES) {
      throw new ValidationError("La imagen supera el tamaño máximo de 8 MB.");
    }

    // Cada «Cambiar foto» es una subida nueva: se limita cuántas quedan sin usar.
    const now = this.now();
    const pending = await this.uploads.countPendingSince(
      input.uploaderKey,
      new Date(now.getTime() - 60 * 60_000),
    );
    if (pending >= this.policy.maxPendingPerHour) {
      throw new RateLimitedError(
        "Subiste muchas fotos sin enviar un reporte. Envía el reporte con una de ellas o espera unos minutos.",
      );
    }

    const detection = await this.detector.detectAnimal(
      input.content,
      input.originalName,
      MIME_BY_IMAGE_TYPE[type],
    );
    const stored = await this.storage.save(input.content, type);
    const upload = await this.uploads.record({
      photoUrl: stored.url,
      storagePath: stored.path,
      uploaderKey: input.uploaderKey,
      uploaderId: input.uploaderId,
      isAnimalDetected: detection.hasAnimal,
      confidence: Number.isFinite(detection.confidence) ? detection.confidence : 0,
      detectedLabel: detection.label || "desconocido",
      expiresAt: new Date(now.getTime() + this.policy.ttlMinutes * 60_000),
    });

    return {
      photoUrl: upload.photoUrl,
      isAnimalDetected: detection.hasAnimal,
      confidence: detection.confidence,
      detectedLabel: detection.label,
      expiresAt: upload.expiresAt,
      warning:
        detection.label === "no_se_pudo_analizar"
          ? "No se pudo analizar la foto. Puedes cambiarla o continuar de todos modos para que un rescatista la revise."
          : !detection.hasAnimal
            ? "La foto no parece mostrar un animal. ¿Deseas cambiar la foto o continuar de todos modos?"
            : null,
    };
  }
}
