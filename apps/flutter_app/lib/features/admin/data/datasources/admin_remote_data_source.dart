import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/managed_account.dart';
import '../models/managed_account_model.dart';

/// Endpoints `/api/v1/admin/*` (protegidos con `authenticateJWT` + `requireAdmin`).
class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<ManagedAccount>> accounts(AccountFilter filter) async {
    final data = await _api.get(
      '/api/v1/admin/accounts',
      query: filter.api.isEmpty ? null : {'status': filter.api},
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
}
