import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/managed_account.dart';
import '../../domain/entities/operational_metrics.dart';
import '../../domain/entities/system_config.dart';
import '../models/managed_account_model.dart';
import '../models/operational_metrics_model.dart';
import '../models/system_config_model.dart';

/// Endpoints `/api/v1/admin/*` (protegidos con `authenticateJWT` + `requireAdmin`).
class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<ManagedAccount>> accounts(AccountFilter filter) async {
    final query = <String, String>{};
    if (filter.api.isNotEmpty) query['status'] = filter.api;
    if (filter.includeAll) query['includeAll'] = 'true';

    final data = await _api.get(
      '/api/v1/admin/accounts',
      query: query.isEmpty ? null : query,
    );
    return ((data['accounts'] as List?) ?? const [])
        .map((e) => ManagedAccountModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> setStatus(String id, AccountStatus status) async {
    final data = await _api.patch('/api/v1/admin/accounts/$id/status', {
      'status': status.api,
    });
    return (data['message'] as String?) ?? 'Cuenta actualizada.';
  }

  Future<String> updateRole(String id, UserRole role) async {
    final data = await _api.patch('/api/v1/admin/accounts/$id/role', {
      'role': role.api,
    });
    return (data['message'] as String?) ?? 'Rol actualizado.';
  }

  Future<OperationalMetrics> metrics() async =>
      OperationalMetricsModel.fromJson(await _api.get('/api/v1/admin/metrics'));

  Future<SystemConfig> config() async =>
      SystemConfigModel.fromJson(await _api.get('/api/v1/admin/config'));

  Future<SystemConfig> updateConfig(SystemConfig cfg) async =>
      SystemConfigModel.fromJson(
        await _api.patch('/api/v1/admin/config', {
          'duplicateRadiusMeters': cfg.duplicateRadiusMeters,
          'duplicateWindowMinutes': cfg.duplicateWindowMinutes,
          'duplicateMinTextSimilarity': cfg.duplicateMinTextSimilarity,
          'weightSeverity': cfg.weightSeverity,
          'weightAge': cfg.weightAge,
          'weightDistance': cfg.weightDistance,
        }),
      );
}
