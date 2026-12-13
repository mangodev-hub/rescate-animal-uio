// Entidad Reporte y sus valores (RF02–RF08). Dominio puro, sin dependencias de Prisma ni HTTP.

// RF05 (HU05)
export const SEVERITIES = ["ESTABLE", "NECESITA_AYUDA", "URGENTE"] as const;
export type Severity = (typeof SEVERITIES)[number];

export const CONDITIONS = ["HERIDO", "ATROPELLADO", "SIN_COMIDA", "ATRAPADO"] as const;
export type Condition = (typeof CONDITIONS)[number];

// RF03 (HU03)
export const VERIFICATION_STATUSES = ["VERIFICADO", "POR_VERIFICAR", "DESCARTADO"] as const;
export type VerificationStatus = (typeof VERIFICATION_STATUSES)[number];

export const DEFAULT_DISCARD_REASON = "no es un animal";

export interface Report {
  id: string;
  trackingCode: string;
  photoUrl: string;
  isAnimalDetected: boolean;
  confidenceScore: number;
  detectedLabel: string | null;
  verificationStatus: VerificationStatus;
  discardReason: string | null;
  description: string | null;
  /** Ver `REPORT_STATUSES` en reportLifecycle.ts. */
  status: string;
  createdAt: Date;
  updatedAt: Date;
  latitude: number | null;
  longitude: number | null;
  sector: string | null;
  severity: Severity | null;
  conditions: string[];
  parentReportId: string | null;
  linkedReportsCount: number;
  userId: string | null;
  assignedToId: string | null;
  assignedAt: Date | null;
  assignedToName?: string | null;
}

/** RF08: entrada de la bitácora pública de atención. */
export interface ReportNote {
  id: string;
  reportId: string;
  authorId: string | null;
  status: string;
  note: string | null;
  createdAt: Date;
}

export const isSeverity = (value: unknown): value is Severity =>
  typeof value === "string" && (SEVERITIES as readonly string[]).includes(value);

export const isCondition = (value: unknown): value is Condition =>
  typeof value === "string" && (CONDITIONS as readonly string[]).includes(value);

/** Rango de gravedad: sirve para que un caso principal herede la más alta. */
export const severityRank = (severity: Severity | null) =>
  severity ? SEVERITIES.indexOf(severity) : -1;

export const maxSeverity = (a: Severity | null, b: Severity | null): Severity | null =>
  severityRank(a) >= severityRank(b) ? a : b;

/**
 * RF03: solo se descartan reportes que la IA marcó «por verificar» y que siguen
 * abiertos. Devuelve el motivo del rechazo, o `null` si se puede descartar.
 */
export function discardError(report: Pick<Report, "verificationStatus" | "status">): string | null {
  if (report.verificationStatus === "DESCARTADO" || report.status === "DESCARTADO") {
    return "Este reporte ya fue descartado.";
  }
  if (report.verificationStatus !== "POR_VERIFICAR") {
    return "Solo se pueden descartar reportes marcados «por verificar».";
  }
  if (report.status === "CERRADO" || report.status === "CANCELADO") {
    return "El caso ya está cerrado y no admite más cambios.";
  }
  return null;
}

/** RF06: los reportes unidos a un caso se gestionan desde el caso principal. */
export const linkedReportError = (report: Pick<Report, "parentReportId">) =>
  report.parentReportId
    ? "Este reporte está unido a otro caso. Gestiona el caso principal."
    : null;

/** Valida una coordenada WGS84; devuelve `null` si falta o está fuera de rango. */
export function parseCoordinate(value: unknown, min: number, max: number): number | null {
  if (value === undefined || value === null || value === "") return null;
  const parsed = Number(value);
  return Number.isFinite(parsed) && parsed >= min && parsed <= max ? parsed : null;
}

export const parseLatitude = (value: unknown) => parseCoordinate(value, -90, 90);
export const parseLongitude = (value: unknown) => parseCoordinate(value, -180, 180);

/** Texto libre recortado; `null` si viene vacío o no es texto. */
export function cleanText(value: unknown, maxLength: number): string | null {
  if (typeof value !== "string") return null;
  const text = value.trim();
  return text ? text.slice(0, maxLength) : null;
}
