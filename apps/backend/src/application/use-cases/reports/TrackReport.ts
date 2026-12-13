import { NotFoundError } from "../../../domain/errors";
import { TIMELINE_STEPS, timelineStepFor, type TimelineStep } from "../../../domain/reportLifecycle";
import { normalizeTrackingCode } from "../../../domain/trackingCode";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/** Mensaje único para códigos mal escritos o inexistentes: no revela nada de otros reportes. */
export const TRACKING_NOT_FOUND =
  "No encontramos un reporte con ese código. Revisa que esté bien escrito.";

export interface TimelineEntry {
  step: TimelineStep;
  reached: boolean;
  current: boolean;
  at: Date | null;
}

/**
 * RF08 (HU08): vista pública del estado del caso por código de seguimiento.
 * Solo expone información pública (sin datos del ciudadano ni del rescatista).
 */
export class TrackReport {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(rawCode: unknown) {
    const code = normalizeTrackingCode(rawCode);
    if (!code) throw new NotFoundError(TRACKING_NOT_FOUND);
    const own = await this.reports.findByTrackingCode(code);
    if (!own) throw new NotFoundError(TRACKING_NOT_FOUND);

    // Un reporte asociado (RF06) muestra el avance del caso principal.
    const caseReport = own.parentReportId
      ? ((await this.reports.findById(own.parentReportId)) ?? own)
      : own;
    const notes = await this.reports.listNotes(caseReport.id);

    const currentStep = timelineStepFor(caseReport.status);
    const currentIndex = TIMELINE_STEPS.indexOf(currentStep);
    const timeline: TimelineEntry[] = TIMELINE_STEPS.map((step, index) => {
      const firstNote = notes.find((n) => timelineStepFor(n.status) === step);
      return {
        step,
        reached: index <= currentIndex,
        current: index === currentIndex,
        at: step === "REPORTADO" ? caseReport.createdAt : (firstNote?.createdAt ?? null),
      };
    });
    const last = [...notes].reverse().find((n) => n.note && n.note.trim());

    return {
      trackingCode: own.trackingCode,
      title: own.description || "Reporte rápido",
      photoUrl: own.photoUrl,
      severity: caseReport.severity ?? own.severity,
      conditions: caseReport.conditions,
      createdAt: own.createdAt,
      caseCreatedAt: caseReport.createdAt,
      status: caseReport.status,
      currentStep,
      timeline,
      lastNote: last ? { status: last.status, note: last.note, createdAt: last.createdAt } : null,
      verificationStatus: caseReport.verificationStatus,
      discardReason: caseReport.discardReason,
      location: {
        latitude: caseReport.latitude,
        longitude: caseReport.longitude,
        sector: caseReport.sector,
      },
      linkedToCase: own.parentReportId ? caseReport.trackingCode : null,
      linkedReportsCount: caseReport.linkedReportsCount,
      updatedAt: caseReport.updatedAt,
    };
  }
}
