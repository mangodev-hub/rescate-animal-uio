import { ConflictError, NotFoundError, ValidationError } from "../../../domain/errors";
import { maxSeverity } from "../../../domain/report";
import { FINAL_STATUSES } from "../../../domain/reportLifecycle";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * HU10: consolida un reporte duplicado dentro de un caso principal, heredando la
 * gravedad más alta y combinando condiciones sin duplicar la alerta.
 */
export class MergeDuplicateReports {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: {
    duplicateId: unknown;
    targetId: unknown;
    authorId: string;
  }) {
    if (
      typeof input.duplicateId !== "string" ||
      typeof input.targetId !== "string" ||
      !input.duplicateId.trim() ||
      !input.targetId.trim()
    ) {
      throw new ValidationError("Debes indicar los dos reportes a unir.");
    }
    const duplicateId = input.duplicateId.trim();
    const targetId = input.targetId.trim();
    if (duplicateId === targetId) {
      throw new ValidationError("No se puede unir un reporte consigo mismo.");
    }

    const [duplicate, target] = await Promise.all([
      this.reports.findById(duplicateId),
      this.reports.findById(targetId),
    ]);
    if (!duplicate || !target) {
      throw new NotFoundError("Uno de los reportes indicados no existe.");
    }
    if (duplicate.parentReportId || target.parentReportId) {
      throw new ConflictError("Uno de los reportes ya forma parte de otro caso unido.");
    }
    if (
      FINAL_STATUSES.includes(duplicate.status) ||
      FINAL_STATUSES.includes(target.status) ||
      duplicate.verificationStatus === "DESCARTADO" ||
      target.verificationStatus === "DESCARTADO"
    ) {
      throw new ConflictError("Solo se pueden unir casos abiertos y no descartados.");
    }

    const merged = await this.reports.mergeDuplicate({
      duplicateId,
      targetId,
      severity: maxSeverity(target.severity, duplicate.severity),
      conditions: [...new Set([...target.conditions, ...duplicate.conditions])],
      authorId: input.authorId,
    });

    return {
      message: `Se unió el reporte ${duplicate.trackingCode} al caso ${target.trackingCode}.`,
      report: merged,
    };
  }
}
