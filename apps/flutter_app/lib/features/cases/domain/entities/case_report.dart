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
    this.priorityScore,
    this.distanceMeters,
    this.assignedToId,
    this.assignedToName,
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

  /// Puntaje entero (0–100) calculado por el backend (HU09).
  final int? priority;
  final double? priorityScore;
  final int? distanceMeters;
  final String? assignedToId;
  final String? assignedToName;
  final String? lastNote;
  final String? parentReportId;

  bool get hasPoint => latitude != null && longitude != null;
  bool get isActive => isActiveStatus(status);
  bool get isAssigned => assignedToId != null && assignedToId!.isNotEmpty;

  /// HU11: el rescatista puede asignarse un caso abierto si aún no tiene responsable.
  bool get canBeAssigned =>
      parentReportId == null &&
      !isAssigned &&
      !finalStatuses.contains(status) &&
      verificationStatus != 'DESCARTADO';

  /// HU11: puede agregar nota si el caso sigue abierto.
  bool get canAddNote =>
      parentReportId == null &&
      !finalStatuses.contains(status) &&
      verificationStatus != 'DESCARTADO';

  /// RF08: el rescatista puede avanzarlo (incluye «Rescatado» → «Cerrado»).
  bool get canAdvance =>
      parentReportId == null && nextCaseSteps(status).isNotEmpty;

  /// RF03: solo se descartan reportes «por verificar» que siguen abiertos.
  bool get canBeDiscarded =>
      parentReportId == null &&
      verificationStatus == 'POR_VERIFICAR' &&
      !finalStatuses.contains(status);
}

/// Filtros del panel del rescatista (HU09, HU10, RF03).
enum RescuerFilter {
  porPrioridad('PRIORIDAD'),
  asignados('ASIGNADOS'),
  posiblesDuplicados('DUPLICADOS'),
  porVerificar('POR_VERIFICAR'),
  todos('');

  const RescuerFilter(this.api);
  final String api;
}
