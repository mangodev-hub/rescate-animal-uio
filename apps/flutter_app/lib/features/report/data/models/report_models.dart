import 'dart:typed_data';

import '../../domain/entities/entities.dart';

/// Mapeo JSON ⇄ entidades del flujo de reporte.
abstract final class ReportModels {
  static PhotoAnalysis photoFromJson(
    Map<String, dynamic> json,
    Uint8List bytes,
  ) => PhotoAnalysis(
    photoUrl: json['photoUrl'] as String,
    isAnimalDetected: json['isAnimalDetected'] == true,
    confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    detectedLabel: (json['detectedLabel'] as String?) ?? '',
    warning: json['warning'] as String?,
    bytes: bytes,
  );

  static DuplicateCandidate duplicateFromJson(Map<String, dynamic> json) =>
      DuplicateCandidate(
        id: json['id'] as String,
        trackingCode: json['trackingCode'] as String,
        description: json['description'] as String?,
        photoUrl: json['photoUrl'] as String,
        sector: json['sector'] as String?,
        severity: json['severity'] as String?,
        status: (json['status'] as String?) ?? 'REPORTADO',
        createdAt: DateTime.parse(json['createdAt'] as String),
        distanceMeters: (json['distanceMeters'] as num).round(),
        textSimilarity: (json['textSimilarity'] as num?)?.toDouble(),
        linkedReportsCount: (json['linkedReportsCount'] as num?)?.toInt() ?? 0,
      );

  static CreatedReport createdFromJson(Map<String, dynamic> json) =>
      CreatedReport(
        trackingCode: json['trackingCode'] as String,
        message: (json['message'] as String?) ?? 'Reporte enviado.',
        linkedToTrackingCode: json['linkedToTrackingCode'] as String?,
      );

  static Map<String, dynamic> draftToJson(ReportDraft draft) => {
    'photoUrl': draft.photo.photoUrl,
    'continuedAnyway': draft.continuedAnyway,
    'description': draft.description,
    'latitude': draft.location.latitude,
    'longitude': draft.location.longitude,
    'sector': draft.location.sector,
    'severity': draft.severity?.api,
    'conditions': draft.conditions.map((c) => c.api).toList(),
    'parentReportId': ?draft.parentReportId,
  };
}
