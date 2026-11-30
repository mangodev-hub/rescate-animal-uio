import '../../../../core/domain/report_enums.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/case_report.dart';
import '../models/case_report_model.dart';

/// Endpoints autenticados de casos. Los de rescate pasan por
/// `authenticateJWT` + `requireVerifiedRescuer` en el backend.
class CasesRemoteDataSource {
  const CasesRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<CaseReport>> myReports() async =>
      CaseReportModel.listFromJson(await _api.get('/api/v1/user/reports'));

  Future<List<CaseReport>> rescuerReports(RescuerFilter filter) async =>
      CaseReportModel.listFromJson(
        await _api.get(
          '/api/v1/rescuer/reports',
          query: filter.api.isEmpty ? null : {'filter': filter.api},
        ),
      );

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
}
