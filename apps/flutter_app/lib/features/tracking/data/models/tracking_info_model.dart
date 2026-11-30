import '../../../../core/domain/report_enums.dart';
import '../../domain/entities/tracking_info.dart';

/// Mapeo de la respuesta de `GET /api/v1/reports/track/:code`.
abstract final class TrackingInfoModel {
  static TrackingInfo fromJson(Map<String, dynamic> json) {
    final location = (json['location'] as Map<String, dynamic>?) ?? const {};
    final note = json['lastNote'] as Map<String, dynamic>?;
    return TrackingInfo(
      trackingCode: json['trackingCode'] as String,
      title: (json['title'] as String?) ?? 'Reporte rápido',
      photoUrl: (json['photoUrl'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: (json['status'] as String?) ?? 'REPORTADO',
      currentStep: CaseStep.fromApi(json['currentStep'] as String?),
      timeline: ((json['timeline'] as List?) ?? const [])
          .map((e) => _timelineFromJson(e as Map<String, dynamic>))
          .toList(),
      severity: Severity.fromApi(json['severity'] as String?),
      conditions: ((json['conditions'] as List?) ?? const [])
          .map((e) => AnimalCondition.fromApi(e as String))
          .whereType<AnimalCondition>()
          .toList(),
      lastNote: note == null
          ? null
          : RescuerNote(
              status: (note['status'] as String?) ?? '',
              note: (note['note'] as String?) ?? '',
              createdAt: DateTime.parse(note['createdAt'] as String),
            ),
      latitude: (location['latitude'] as num?)?.toDouble(),
      longitude: (location['longitude'] as num?)?.toDouble(),
      sector: location['sector'] as String?,
      linkedToCase: json['linkedToCase'] as String?,
      verificationStatus:
          (json['verificationStatus'] as String?) ?? 'VERIFICADO',
      discardReason: json['discardReason'] as String?,
      linkedReportsCount: (json['linkedReportsCount'] as num?)?.toInt() ?? 0,
    );
  }

  static TimelineEntry _timelineFromJson(Map<String, dynamic> json) =>
      TimelineEntry(
        step: CaseStep.fromApi(json['step'] as String?),
        reached: json['reached'] == true,
        current: json['current'] == true,
        at: json['at'] == null ? null : DateTime.parse(json['at'] as String),
      );
}
