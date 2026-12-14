import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/managed_account.dart';
import '../../domain/entities/operational_metrics.dart';
import '../../domain/entities/system_config.dart';
import '../../domain/usecases/get_managed_accounts.dart';
import '../../domain/usecases/get_operational_metrics.dart';
import '../../domain/usecases/get_system_config.dart';
import '../../domain/usecases/revoke_verification.dart';
import '../../domain/usecases/update_account_role.dart';
import '../../domain/usecases/update_system_config.dart';
import '../../domain/usecases/verify_account.dart';

/// Estado del panel de administración (HU12 y HU13).
class AdminController extends ChangeNotifier {
  AdminController({
    required this._getManagedAccounts,
    required this._verifyAccount,
    required this._revokeVerification,
    required this._updateAccountRole,
    required this._getOperationalMetrics,
    required this._getSystemConfig,
    required this._updateSystemConfig,
  });

  final GetManagedAccounts _getManagedAccounts;
  final VerifyAccount _verifyAccount;
  final RevokeVerification _revokeVerification;
  final UpdateAccountRole _updateAccountRole;
  final GetOperationalMetrics _getOperationalMetrics;
  final GetSystemConfig _getSystemConfig;
  final UpdateSystemConfig _updateSystemConfig;

  AccountFilter filter = AccountFilter.pendientes;
  List<ManagedAccount> accounts = const [];
  OperationalMetrics? metrics;
  SystemConfig? config;
  bool loading = true;
  bool savingConfig = false;
  Failure? failure;

  /// Cuenta cuya acción está en curso (para mostrar el indicador en su tarjeta).
  String? busyId;

  Future<void> load() async {
    loading = true;
    failure = null;
    notifyListeners();

    final results = await Future.wait([
      _getManagedAccounts(filter),
      _getOperationalMetrics(const NoParams()),
      _getSystemConfig(const NoParams()),
    ]);
    loading = false;

    final accountsRes = results[0] as Result<List<ManagedAccount>>;
    final metricsRes = results[1] as Result<OperationalMetrics>;
    final configRes = results[2] as Result<SystemConfig>;

    accountsRes.fold((f) {
      failure = f;
      accounts = const [];
    }, (value) => accounts = value);
    metricsRes.fold((f) => failure ??= f, (value) => metrics = value);
    configRes.fold((f) => failure ??= f, (value) => config = value);

    notifyListeners();
  }

  Future<void> changeFilter(AccountFilter value) async {
    filter = value;
    loading = true;
    failure = null;
    notifyListeners();
    final result = await _getManagedAccounts(filter);
    loading = false;
    result.fold((f) {
      failure = f;
      accounts = const [];
    }, (value) => accounts = value);
    notifyListeners();
  }

  Future<Result<String>> verify(ManagedAccount account) =>
      _runAccountAction(account, _verifyAccount(account));

  Future<Result<String>> revoke(ManagedAccount account) =>
      _runAccountAction(account, _revokeVerification(account));

  Future<Result<String>> changeRole(ManagedAccount account, UserRole role) =>
      _runAccountAction(
        account,
        _updateAccountRole(
          UpdateAccountRoleParams(account: account, role: role),
        ),
      );

  Future<Result<SystemConfig>> saveConfig(SystemConfig next) async {
    savingConfig = true;
    notifyListeners();
    final result = await _updateSystemConfig(next);
    savingConfig = false;
    result.fold((_) {}, (saved) => config = saved);
    notifyListeners();
    return result;
  }

  Future<Result<String>> _runAccountAction(
    ManagedAccount account,
    Future<Result<String>> action,
  ) async {
    busyId = account.id;
    notifyListeners();
    final result = await action;
    busyId = null;
    if (result.isOk) {
      await load();
    } else {
      notifyListeners();
    }
    return result;
  }
}
