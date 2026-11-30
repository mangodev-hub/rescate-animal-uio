import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/managed_account.dart';

/// Contrato de administración de cuentas (solo rol ADMIN).
abstract interface class AdminRepository {
  Future<Result<List<ManagedAccount>>> getAccounts(AccountFilter filter);

  /// Devuelve el mensaje de confirmación del servidor.
  Future<Result<String>> setAccountStatus(
    String accountId,
    AccountStatus status,
  );
}
