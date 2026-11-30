import { ConflictError, NotFoundError, ValidationError } from "../../../domain/errors";
import { cleanText, linkedReportError, type Report } from "../../../domain/report";
import {
  RESCUER_ASSIGNABLE_STATUSES,
  statusTransitionError,
  type RescuerAssignableStatus,
} from "../../../domain/reportLifecycle";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * RF08: el rescatista verificado avanza el ciclo de vida y deja una nota pública.
 * El caso nunca retrocede ni se reabre (409 Conflict si se intenta).
 */
export class UpdateCaseStatus {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: {
    reportId: string;
    status: unknown;
    note?: unknown;
    authorId: string;
  }): Promise<{ message: string; report: Report }> {
    const allowed: readonly unknown[] = RESCUER_ASSIGNABLE_STATUSES;
    if (!allowed.includes(input.status)) {
      throw new ValidationError("Estado no válido. Usa EN_RUTA, RESCATADO o CERRADO.");
    }
    const status = input.status as RescuerAssignableStatus;
    const existing = await this.reports.findById(input.reportId);
    if (!existing) throw new NotFoundError("Reporte no encontrado.");

    const ruleError = linkedReportError(existing) ?? statusTransitionError(existing.status, status);
    if (ruleError) throw new ConflictError(ruleError);

    const report = await this.reports.changeStatus({
      reportId: existing.id,
      status,
      note: cleanText(input.note, 500),
      authorId: input.authorId,
    });
    return { message: "Estado del caso actualizado.", report };
  }
}
