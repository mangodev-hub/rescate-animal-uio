import '../../domain/entities/operational_metrics.dart';

abstract final class OperationalMetricsModel {
  static OperationalMetrics fromJson(Map<String, dynamic> json) {
    final raw = (json['metrics'] as Map<String, dynamic>?) ?? json;
    final zones = ((raw['topZones'] as List?) ?? const [])
        .map(
          (z) => ZoneIncidence(
            sector:
                (z as Map<String, dynamic>)['sector'] as String? ??
                'Sin sector',
            count: (z['count'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();

    return OperationalMetrics(
      avgResponseMinutes: (raw['avgResponseMinutes'] as num?)?.toInt(),
      resolvedCases: (raw['resolvedCases'] as num?)?.toInt() ?? 0,
      detectedDuplicates: (raw['detectedDuplicates'] as num?)?.toInt() ?? 0,
      openCriticalAlerts: (raw['openCriticalAlerts'] as num?)?.toInt() ?? 0,
      totalCases: (raw['totalCases'] as num?)?.toInt() ?? 0,
      topZones: zones,
    );
  }
}
