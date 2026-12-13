import { findDuplicatePairs, type ActiveComparableReport } from "../../../domain/duplicates";
import { ACTIVE_STATUSES } from "../../../domain/reportLifecycle";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";
import type { SystemConfigPort } from "../../ports/SystemConfigPort";

/**
 * HU10: lista pares de casos principales activos que podrían ser duplicados
 * según los parámetros vigentes (distancia Haversine, ventana y similitud coseno).
 */
export class ListDuplicatePairs {
  constructor(
    private readonly reports: ReportRepositoryPort,
    private readonly systemConfig: SystemConfigPort,
  ) {}

  async execute() {
    const [cfg, cases, dismissedKeys] = await Promise.all([
      this.systemConfig.get(),
      this.reports.listCases({ statuses: ACTIVE_STATUSES }),
      this.reports.listDismissedDuplicatePairs(),
    ]);

    const comparable: ActiveComparableReport[] = cases
      .filter((r) => r.verificationStatus !== "DESCARTADO" && r.latitude !== null && r.longitude !== null)
      .map((r) => ({
        id: r.id,
        trackingCode: r.trackingCode,
        description: r.description,
        photoUrl: r.photoUrl,
        sector: r.sector,
        severity: r.severity,
        status: r.status,
        createdAt: r.createdAt,
        latitude: r.latitude!,
        longitude: r.longitude!,
        linkedReportsCount: r.linkedReportsCount,
      }));

    const pairs = findDuplicatePairs(
      comparable,
      {
        radiusMeters: cfg.duplicateRadiusMeters,
        windowHours: cfg.duplicateWindowMinutes / 60,
        minTextSimilarity: cfg.duplicateMinTextSimilarity,
      },
      dismissedKeys,
    );

    return {
      pairs,
      rules: {
        radiusMeters: cfg.duplicateRadiusMeters,
        windowMinutes: cfg.duplicateWindowMinutes,
        minTextSimilarity: cfg.duplicateMinTextSimilarity,
      },
    };
  }
}
