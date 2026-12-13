/// Zona de Quito con conteo de casos reportados (HU12).
class ZoneIncidence {
  const ZoneIncidence({required this.sector, required this.count});

  final String sector;
  final int count;
}

/// Indicadores operativos calculados desde PostgreSQL (HU12).
class OperationalMetrics {
  const OperationalMetrics({
    required this.resolvedCases,
    required this.detectedDuplicates,
    required this.openCriticalAlerts,
    required this.totalCases,
    required this.topZones,
    this.avgResponseMinutes,
  });

  final int? avgResponseMinutes;
  final int resolvedCases;
  final int detectedDuplicates;
  final int openCriticalAlerts;
  final int totalCases;
  final List<ZoneIncidence> topZones;
}
