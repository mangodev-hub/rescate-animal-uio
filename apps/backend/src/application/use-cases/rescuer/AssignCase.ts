import { ConflictError, NotFoundError } from "../../../domain/errors";
import { linkedReportError } from "../../../domain/report";
import { FINAL_STATUSES } from "../../../domain/reportLifecycle";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * HU11: permite que un rescatista o fundación verificada se asigne un caso abierto.
 */
export class AssignCase {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: { reportId: string; rescuerId: string }) {
    const existing = await this.reports.findById(input.reportId);
    if (!existing) throw new NotFoundError("Reporte no encontrado.");

    const linkedErr = linkedReportError(existing);
    if (linkedErr) throw new ConflictError(linkedErr);

    if (FINAL_STATUSES.includes(existing.status) || existing.verificationStatus === "DESCARTADO") {
      throw new ConflictError("No puedes asignarte un caso cerrado o descartado.");
    }
    if (existing.assignedToId === input.rescuerId) {
      return { message: "Este caso ya está asignado a tu cuenta.", report: existing };
    }
    if (existing.assignedToId && existing.assignedToId !== input.rescuerId) {
      throw new ConflictError("Este caso ya fue tomado por otro rescatista o fundación.");
    }

    const report = await this.reports.assignCase(existing.id, input.rescuerId);
    return { message: "Caso asignado correctamente. Aparece en «Asignados».", report };
  }
}
