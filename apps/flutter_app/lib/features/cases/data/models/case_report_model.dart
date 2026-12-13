import '../../../../core/domain/report_enums.dart';
import '../../domain/entities/case_report.dart';

abstract final class CaseReportModel {
  static CaseReport fromJson(Map<String, dynamic> json) {
    final note = json['lastNote'] as Map<String, dynamic>?;
    final id = json['id'] as String;
    return CaseReport(
      id: id,
      trackingCode:
          (json['trackingCode'] as String?) ?? id.substring(0, 8).toUpperCase(),
      photoUrl: (json['photoUrl'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'REPORTADO',
      verificationStatus:
          (json['verificationStatus'] as String?) ?? 'VERIFICADO',
      createdAt: DateTime.parse(json['createdAt'] as String),
      description: json['description'] as String?,
      detectedLabel: json['detectedLabel'] as String?,
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble(),
      discardReason: json['discardReason'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      sector: json['sector'] as String?,
      severity: Severity.fromApi(json['severity'] as String?),
      conditions: ((json['conditions'] as List?) ?? const [])
          .map((e) => AnimalCondition.fromApi(e as String))
          .whereType<AnimalCondition>()
          .toList(),
      linkedReportsCount: (json['linkedReportsCount'] as num?)?.toInt() ?? 0,
      priority: (json['priority'] as num?)?.toInt(),
      priorityScore: (json['priorityScore'] as num?)?.toDouble(),
      distanceMeters: (json['distanceMeters'] as num?)?.toInt(),
      assignedToId: json['assignedToId'] as String?,
      assignedToName: json['assignedToName'] as String?,
      lastNote: note?['note'] as String?,
      parentReportId: json['parentReportId'] as String?,
    );
  }

  static List<CaseReport> listFromJson(Map<String, dynamic> data) =>
      ((data['reports'] as List?) ?? const [])
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
}
