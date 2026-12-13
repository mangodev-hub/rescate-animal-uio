import type { Report, ReportNote, Severity, VerificationStatus } from "../../domain/report";

export interface NewReport {
  trackingCode: string;
  photoUrl: string;
  isAnimalDetected: boolean;
  confidenceScore: number;
  detectedLabel: string;
  verificationStatus: VerificationStatus;
  description: string;
  status: string;
  userId: string | null;
  latitude: number | null;
  longitude: number | null;
  sector: string | null;
  severity: Severity;
  conditions: string[];
  parentReportId: string | null;
}

/**
 * RF06: datos que el caso principal hereda al asociarle un reporte. El contador
 * `linked_reports_count` lo mantiene un trigger de la base.
 */
export interface ParentCaseUpdate {
  id: string;
  severity: Severity | null;
  conditions: string[];
}

export interface StatusChange {
  reportId: string;
  status: string;
  /** Nota pública de la bitácora (RF08). */
  note: string | null;
  authorId: string;
  verificationStatus?: VerificationStatus;
  discardReason?: string;
}

export interface RescuerReportFilter {
  verificationStatus?: VerificationStatus;
  statuses?: string[];
  assignedToId?: string;
}

export interface OperationalMetrics {
  avgResponseMinutes: number | null;
  resolvedCases: number;
  detectedDuplicates: number;
  openCriticalAlerts: number;
  totalCases: number;
  topZones: Array<{ sector: string; count: number }>;
}

export type ReportWithLastNote = Report & { lastNote: ReportNote | null };

/** Persistencia de reportes y de su bitácora de atención. */
export interface ReportRepositoryPort {
  findById(id: string): Promise<Report | null>;
  findByTrackingCode(trackingCode: string): Promise<Report | null>;
  /** Reporte creado con esa foto (una foto genera como máximo un reporte). */
  findByPhotoUrl(photoUrl: string): Promise<Report | null>;
  trackingCodeExists(trackingCode: string): Promise<boolean>;
  /** Crea el reporte y, si se asocia a un caso (RF06), actualiza el principal en la misma transacción. */
  create(data: NewReport, parent?: ParentCaseUpdate): Promise<Report>;
  listByUser(userId: string): Promise<Report[]>;
  /** Pasa los reportes de una sesión anónima a la cuenta registrada. Devuelve cuántos. */
  reassignOwner(fromUserId: string, toUserId: string): Promise<number>;
  /** Casos principales (sin reportes asociados) con su última entrada de bitácora. */
  listCases(filter: RescuerReportFilter): Promise<ReportWithLastNote[]>;
  listNotes(reportId: string): Promise<ReportNote[]>;
  /** Cambia el estado y registra la nota en la bitácora en una sola transacción. */
  changeStatus(change: StatusChange): Promise<Report>;
  /** HU11: asigna un caso a un rescatista o fundación verificada. */
  assignCase(reportId: string, rescuerId: string): Promise<Report>;
  /** HU11: agrega una nota de bitácora manteniendo el estado vigente. */
  addNote(input: {
    reportId: string;
    authorId: string;
    status: string;
    note: string;
  }): Promise<ReportNote>;
  /** HU10: une un caso duplicado al caso principal (y reasigna hijos/notas). */
  mergeDuplicate(input: {
    duplicateId: string;
    targetId: string;
    severity: Severity | null;
    conditions: string[];
    authorId: string;
  }): Promise<Report>;
  /** HU10: claves canónicas `<idA>::<idB>` marcadas como «Son distintos». */
  listDismissedDuplicatePairs(): Promise<Set<string>>;
  dismissDuplicatePair(reportAId: string, reportBId: string, userId: string): Promise<void>;
  /** HU12: indicadores operativos calculados sobre PostgreSQL. */
  getOperationalMetrics(): Promise<OperationalMetrics>;
}
