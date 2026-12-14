import '../../../../core/domain/report_enums.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/case_report.dart';
import '../../domain/entities/duplicate_pair.dart';
import '../models/case_report_model.dart';
import '../models/duplicate_pair_model.dart';

/// Endpoints autenticados de casos (HU09–HU11). Los de rescate pasan por
/// `authenticateJWT` + `requireVerifiedRescuer` en el backend.
class CasesRemoteDataSource {
  const CasesRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<CaseReport>> myReports() async =>
      CaseReportModel.listFromJson(await _api.get('/api/v1/user/reports'));

  Future<List<CaseReport>> rescuerReports(
    RescuerFilter filter, {
    double? lat,
    double? lng,
  }) async {
    final query = <String, String>{};
    if (filter.api.isNotEmpty) query['filter'] = filter.api;
    if (lat != null && lng != null) {
      query['lat'] = lat.toString();
      query['lng'] = lng.toString();
    }
    return CaseReportModel.listFromJson(
      await _api.get(
        '/api/v1/rescuer/reports',
        query: query.isEmpty ? null : query,
      ),
    );
  }

  Future<String> assignCase(String id) async {
    final data = await _api.patch(
      '/api/v1/rescuer/reports/$id/assign',
      const {},
    );
    return (data['message'] as String?) ?? 'Caso asignado.';
  }

  Future<String> addNote(String id, String note) async {
    final data = await _api.post('/api/v1/rescuer/reports/$id/notes', {
      'note': note,
    });
    return (data['message'] as String?) ?? 'Nota guardada.';
  }

  Future<String> discard(String id, String reason) async {
    final data = await _api.patch('/api/v1/rescuer/reports/$id/discard', {
      'reason': reason,
    });
    return (data['message'] as String?) ?? 'Reporte descartado.';
  }

  Future<String> updateStatus(String id, CaseStep status, String? note) async {
    final data = await _api.patch('/api/v1/rescuer/reports/$id/status', {
      'status': status.api,
      'note': note,
    });
    return (data['message'] as String?) ?? 'Estado actualizado.';
  }

  Future<List<DuplicatePair>> duplicatePairs() async =>
      DuplicatePairModel.listFromJson(
        await _api.get('/api/v1/rescuer/duplicates'),
      );

  Future<String> mergeDuplicate({
    required String duplicateId,
    required String targetId,
  }) async {
    final data = await _api.post('/api/v1/rescuer/duplicates/merge', {
      'duplicateId': duplicateId,
      'targetId': targetId,
    });
    return (data['message'] as String?) ?? 'Reportes consolidados.';
  }

  Future<String> dismissDuplicate(String reportAId, String reportBId) async {
    final data = await _api.post('/api/v1/rescuer/duplicates/dismiss', {
      'reportAId': reportAId,
      'reportBId': reportBId,
    });
    return (data['message'] as String?) ?? 'Sugerencia descartada.';
  }
}
