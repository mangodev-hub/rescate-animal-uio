import { ACTIVE_STATUSES, isActiveStatus, priorityScore } from "../../../domain/reportLifecycle";
import type { RescuerReportFilter, ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * Bandeja del rescatista verificado. Filtros: `POR_VERIFICAR` (RF03) y `ACTIVOS`.
 * Orden: casos activos primero, luego por prioridad (RF05) y antigüedad.
 */
export class ListRescuerReports {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: { filter?: unknown }) {
    const filter: RescuerReportFilter = {};
    if (input.filter === "POR_VERIFICAR") filter.verificationStatus = "POR_VERIFICAR";
    if (input.filter === "ACTIVOS") filter.statuses = ACTIVE_STATUSES;

    const cases = await this.reports.listCases(filter);
    const sorted = cases
      .map((report) => ({ ...report, priority: priorityScore(report.severity, report.conditions) }))
      .sort(
        (a, b) =>
          Number(isActiveStatus(b.status)) - Number(isActiveStatus(a.status)) ||
          b.priority - a.priority ||
          b.createdAt.getTime() - a.createdAt.getTime(),
      );
    return { reports: sorted };
  }
}
