import { parseLatitude, parseLongitude } from "../../../domain/report";
import {
  ACTIVE_STATUSES,
  computeMulticriteriaPriority,
  isActiveStatus,
} from "../../../domain/reportLifecycle";
import type { RescuerReportFilter, ReportRepositoryPort } from "../../ports/ReportRepositoryPort";
import type { SystemConfigPort } from "../../ports/SystemConfigPort";

/**
 * Bandeja del rescatista verificado (HU09 / RF03).
 * Filtros: `PRIORIDAD` (o `ACTIVOS`), `ASIGNADOS`, `POR_VERIFICAR` y `TODOS`.
 * Ordena los casos con el algoritmo multicriterio ponderado:
 * `Puntaje = w1·Gravedad + w2·Antigüedad + w3·Distancia al rescatista`.
 */
export class ListRescuerReports {
  constructor(
    private readonly reports: ReportRepositoryPort,
    private readonly systemConfig?: SystemConfigPort,
    private readonly now: () => number = () => Date.now(),
  ) {}

  async execute(input: {
    filter?: unknown;
    requesterId?: string;
    lat?: unknown;
    lng?: unknown;
  }) {
    const filter: RescuerReportFilter = {};
    if (input.filter === "POR_VERIFICAR") {
      filter.verificationStatus = "POR_VERIFICAR";
    } else if (input.filter === "ACTIVOS" || input.filter === "PRIORIDAD") {
      filter.statuses = ACTIVE_STATUSES;
    } else if (input.filter === "ASIGNADOS" && input.requesterId) {
      filter.assignedToId = input.requesterId;
    }

    const rescuerLat = parseLatitude(input.lat);
    const rescuerLng = parseLongitude(input.lng);
    const cfg = this.systemConfig ? await this.systemConfig.get() : null;
    const weights = cfg
      ? {
          severity: cfg.weightSeverity,
          age: cfg.weightAge,
          distance: cfg.weightDistance,
        }
      : { severity: 0.55, age: 0.25, distance: 0.2 };

    const cases = await this.reports.listCases(filter);
    const currentNow = this.now();

    const sorted = cases
      .map((report) => {
        const result = computeMulticriteriaPriority({
          severity: report.severity,
          conditions: report.conditions,
          createdAt: report.createdAt,
          latitude: report.latitude,
          longitude: report.longitude,
          rescuerLat,
          rescuerLng,
          weights,
          now: currentNow,
        });
        return {
          ...report,
          priorityScore: result.score,
          priority: Math.round(result.score),
          distanceMeters: result.distanceMeters,
          priorityBreakdown: result.breakdown,
        };
      })
      .sort(
        (a, b) =>
          Number(isActiveStatus(b.status)) - Number(isActiveStatus(a.status)) ||
          b.priorityScore - a.priorityScore ||
          b.createdAt.getTime() - a.createdAt.getTime(),
      );

    return { reports: sorted, weights };
  }
}
