import '../../../../core/domain/report_enums.dart';
import '../../domain/entities/duplicate_pair.dart';

abstract final class DuplicatePairModel {
  static DuplicatePairReport _reportFromJson(Map<String, dynamic> json) {
    return DuplicatePairReport(
      id: json['id'] as String,
      trackingCode: (json['trackingCode'] as String?) ?? '',
      photoUrl: (json['photoUrl'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'REPORTADO',
      createdAt: DateTime.parse(json['createdAt'] as String),
      linkedReportsCount: (json['linkedReportsCount'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      sector: json['sector'] as String?,
      severity: Severity.fromApi(json['severity'] as String?),
    );
  }

  static DuplicatePair fromJson(Map<String, dynamic> json) => DuplicatePair(
    reportA: _reportFromJson(json['reportA'] as Map<String, dynamic>),
    reportB: _reportFromJson(json['reportB'] as Map<String, dynamic>),
    distanceMeters: (json['distanceMeters'] as num?)?.toInt() ?? 0,
    timeDiffMinutes: (json['timeDiffMinutes'] as num?)?.toInt() ?? 0,
    textSimilarity: (json['textSimilarity'] as num?)?.toDouble(),
    score: (json['score'] as num?)?.toDouble() ?? 0,
  );

  static List<DuplicatePair> listFromJson(Map<String, dynamic> data) =>
      ((data['pairs'] as List?) ?? const [])
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
}
