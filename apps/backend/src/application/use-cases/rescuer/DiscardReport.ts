import { ConflictError, NotFoundError } from "../../../domain/errors";
import {
  DEFAULT_DISCARD_REASON,
  cleanText,
  discardError,
  linkedReportError,
  type Report,
} from "../../../domain/report";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * RF03: el rescatista verificado descarta un reporte marcado «por verificar»
 * (motivo por defecto «no es un animal»).
 */
export class DiscardReport {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: {
    reportId: string;
    reason?: unknown;
    authorId: string;
  }): Promise<{ message: string; report: Report }> {
    const existing = await this.reports.findById(input.reportId);
    if (!existing) throw new NotFoundError("Reporte no encontrado.");
    const ruleError = linkedReportError(existing) ?? discardError(existing);
    if (ruleError) throw new ConflictError(ruleError);

    const discardReason = cleanText(input.reason, 200) ?? DEFAULT_DISCARD_REASON;
    const report = await this.reports.changeStatus({
      reportId: existing.id,
      status: "DESCARTADO",
      verificationStatus: "DESCARTADO",
      discardReason,
      note: `Reporte descartado: ${discardReason}.`,
      authorId: input.authorId,
    });
    return { message: `Reporte descartado con el motivo «${discardReason}».`, report };
  }
}
