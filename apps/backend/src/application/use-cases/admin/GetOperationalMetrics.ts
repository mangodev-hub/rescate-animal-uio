import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/** HU12: obtiene los indicadores operativos desde PostgreSQL para el administrador. */
export class GetOperationalMetrics {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute() {
    const metrics = await this.reports.getOperationalMetrics();
    return { metrics };
  }
}
