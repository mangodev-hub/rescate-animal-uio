import '../../../../core/domain/report_enums.dart';

class TimelineEntry {
  const TimelineEntry({
    required this.step,
    required this.reached,
    required this.current,
    this.at,
  });

  final CaseStep step;
  final bool reached;
  final bool current;
  final DateTime? at;
}

class RescuerNote {
  const RescuerNote({
    required this.status,
    required this.note,
    required this.createdAt,
  });

  final String status;
  final String note;
  final DateTime createdAt;
}

/// RF08 (HU08): información pública del caso consultado por código.
class TrackingInfo {
  const TrackingInfo({
    required this.trackingCode,
    required this.title,
    required this.photoUrl,
    required this.createdAt,
    required this.status,
    required this.currentStep,
    required this.timeline,
    required this.conditions,
    required this.verificationStatus,
    required this.linkedReportsCount,
    this.severity,
    this.lastNote,
    this.latitude,
    this.longitude,
    this.sector,
    this.linkedToCase,
    this.discardReason,
  });

  final String trackingCode;
  final String title;
  final String photoUrl;
  final DateTime createdAt;
  final String status;
  final CaseStep currentStep;
  final List<TimelineEntry> timeline;
  final Severity? severity;
  final List<AnimalCondition> conditions;
  final RescuerNote? lastNote;
  final double? latitude;
  final double? longitude;
  final String? sector;

  /// Código del caso principal si este reporte se unió a otro (RF06).
  final String? linkedToCase;
  final String verificationStatus;
  final String? discardReason;
  final int linkedReportsCount;

  bool get hasLocation => latitude != null && longitude != null;

  /// Cerrado, cancelado o descartado: el caso ya no cambiará (RF08).
  bool get isClosed => finalStatuses.contains(status);
}
