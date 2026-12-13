import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/managed_account.dart';
import '../../domain/entities/operational_metrics.dart';
import '../../domain/entities/system_config.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._remote);
  final AdminRemoteDataSource _remote;

  @override
  Future<Result<List<ManagedAccount>>> getAccounts(AccountFilter filter) =>
      guard(() => _remote.accounts(filter));

  @override
  Future<Result<String>> setAccountStatus(
    String accountId,
    AccountStatus status,
  ) => guard(() => _remote.setStatus(accountId, status));

  @override
  Future<Result<String>> updateAccountRole(String accountId, UserRole role) =>
      guard(() => _remote.updateRole(accountId, role));

  @override
  Future<Result<OperationalMetrics>> getOperationalMetrics() =>
      guard(_remote.metrics);

  @override
  Future<Result<SystemConfig>> getSystemConfig() => guard(_remote.config);

  @override
  Future<Result<SystemConfig>> updateSystemConfig(SystemConfig config) =>
      guard(() => _remote.updateConfig(config));
}
