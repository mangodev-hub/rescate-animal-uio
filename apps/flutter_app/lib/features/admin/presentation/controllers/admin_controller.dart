import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/managed_account.dart';
import '../../domain/usecases/get_managed_accounts.dart';
import '../../domain/usecases/revoke_verification.dart';
import '../../domain/usecases/verify_account.dart';

/// Estado del panel de verificación de cuentas.
class AdminController extends ChangeNotifier {
  AdminController({
    required this._getManagedAccounts,
    required this._verifyAccount,
    required this._revokeVerification,
  });

  final GetManagedAccounts _getManagedAccounts;
  final VerifyAccount _verifyAccount;
  final RevokeVerification _revokeVerification;

  AccountFilter filter = AccountFilter.pendientes;
  List<ManagedAccount> accounts = const [];
  bool loading = true;
  Failure? failure;

  /// Cuenta cuya acción está en curso (para mostrar el indicador en su tarjeta).
  String? busyId;

  Future<void> load() async {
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

  Future<void> changeFilter(AccountFilter value) async {
    filter = value;
    await load();
  }

  Future<Result<String>> verify(ManagedAccount account) =>
      _run(account, _verifyAccount(account));

  Future<Result<String>> revoke(ManagedAccount account) =>
      _run(account, _revokeVerification(account));

  Future<Result<String>> _run(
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
