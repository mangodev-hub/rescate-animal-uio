import '../../../../core/domain/report_enums.dart';

/// Caso visto por su autor («Mis casos») o por un rescatista verificado (panel).
class CaseReport {
  const CaseReport({
    required this.id,
    required this.trackingCode,
    required this.photoUrl,
    required this.status,
    required this.verificationStatus,
    required this.createdAt,
    required this.conditions,
    required this.linkedReportsCount,
    this.description,
    this.detectedLabel,
    this.confidenceScore,
    this.discardReason,
    this.latitude,
    this.longitude,
    this.sector,
    this.severity,
    this.priority,
    this.lastNote,
    this.parentReportId,
  });

  final String id;
  final String trackingCode;
  final String photoUrl;
  final String status;
  final String verificationStatus;
  final DateTime createdAt;
  final String? description;
  final String? detectedLabel;
  final double? confidenceScore;
  final String? discardReason;
  final double? latitude;
  final double? longitude;
  final String? sector;
  final Severity? severity;
  final List<AnimalCondition> conditions;
  final int linkedReportsCount;

  /// Prioridad calculada por el backend (gravedad + condiciones, RF05).
  final int? priority;
  final String? lastNote;
  final String? parentReportId;

  bool get hasPoint => latitude != null && longitude != null;
  bool get isActive => isActiveStatus(status);

  /// RF08: el rescatista puede avanzarlo (incluye «Rescatado» → «Cerrado»).
  bool get canAdvance =>
      parentReportId == null && nextCaseSteps(status).isNotEmpty;

  /// RF03: solo se descartan reportes «por verificar» que siguen abiertos.
  bool get canBeDiscarded =>
      parentReportId == null &&
      verificationStatus == 'POR_VERIFICAR' &&
      !finalStatuses.contains(status);
}

/// Filtros de la bandeja del rescatista (RF03: «Por verificar»).
enum RescuerFilter {
  porVerificar('POR_VERIFICAR'),
  activos('ACTIVOS'),
  todos('');

  const RescuerFilter(this.api);
  final String api;
}
