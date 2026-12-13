import '../../../../core/domain/report_enums.dart';

/// Resumen de cada reporte dentro de un par candidato a duplicado (HU10).
class DuplicatePairReport {
  const DuplicatePairReport({
    required this.id,
    required this.trackingCode,
    required this.photoUrl,
    required this.status,
    required this.createdAt,
    required this.linkedReportsCount,
    this.description,
    this.sector,
    this.severity,
  });

  final String id;
  final String trackingCode;
  final String photoUrl;
  final String status;
  final DateTime createdAt;
  final int linkedReportsCount;
  final String? description;
  final String? sector;
  final Severity? severity;
}

/// Par de reportes que podrían corresponder al mismo animal (HU10).
class DuplicatePair {
  const DuplicatePair({
    required this.reportA,
    required this.reportB,
    required this.distanceMeters,
    required this.timeDiffMinutes,
    required this.score,
    this.textSimilarity,
  });

  final DuplicatePairReport reportA;
  final DuplicatePairReport reportB;
  final int distanceMeters;
  final int timeDiffMinutes;
  final double? textSimilarity;
  final double score;
}
