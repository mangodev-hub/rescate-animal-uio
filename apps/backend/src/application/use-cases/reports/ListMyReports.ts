import type { Report } from "../../../domain/report";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/** RF02 (CA04): historial «Mis casos» del usuario autenticado. */
export class ListMyReports {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(userId: string): Promise<{ reports: Report[] }> {
    return { reports: await this.reports.listByUser(userId) };
  }
}
