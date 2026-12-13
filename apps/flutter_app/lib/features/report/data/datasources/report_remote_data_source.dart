import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/entities.dart';
import '../models/report_models.dart';

/// Endpoints públicos `/api/v1/reports/*`.
class ReportRemoteDataSource {
  const ReportRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PhotoAnalysis> uploadPhoto(Uint8List bytes, String mimeType) async {
    final data = await _api.uploadImage(
      '/api/v1/reports/upload-photo',
      field: 'photo',
      bytes: bytes,
      filename: mimeType == 'image/png' ? 'reporte.png' : 'reporte.jpg',
      mimeType: mimeType,
    );
    return ReportModels.photoFromJson(data, bytes);
  }

  Future<List<DuplicateCandidate>> checkDuplicates(
    GeoPoint point,
    String? description,
  ) async {
    final data = await _api.post('/api/v1/reports/check-duplicates', {
      'latitude': point.latitude,
      'longitude': point.longitude,
      'description': description,
    }, auth: false);
    return ((data['candidates'] as List?) ?? const [])
        .map((e) => ReportModels.duplicateFromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Usa el JWT si existe (`optionalAuth`) para vincular el reporte a «Mis casos».
  Future<CreatedReport> createReport(ReportDraft draft) async {
    final data = await _api.post(
      '/api/v1/reports',
      ReportModels.draftToJson(draft),
    );
    return ReportModels.createdFromJson(data);
  }
}
