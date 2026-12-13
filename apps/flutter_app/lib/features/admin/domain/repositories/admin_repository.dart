import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/managed_account.dart';
import '../entities/operational_metrics.dart';
import '../entities/system_config.dart';

/// Contrato de administración de cuentas y operación (solo rol ADMIN).
abstract interface class AdminRepository {
  Future<Result<List<ManagedAccount>>> getAccounts(AccountFilter filter);

  /// Devuelve el mensaje de confirmación del servidor.
  Future<Result<String>> setAccountStatus(
    String accountId,
    AccountStatus status,
  );

  /// HU13: actualiza el rol de un usuario registrado.
  Future<Result<String>> updateAccountRole(String accountId, UserRole role);

  /// HU12: obtiene los indicadores operativos desde la base relacional.
  Future<Result<OperationalMetrics>> getOperationalMetrics();

  /// HU12: obtiene los umbrales y pesos vigentes del sistema.
  Future<Result<SystemConfig>> getSystemConfig();

  /// HU12: guarda los nuevos umbrales y pesos en el backend.
  Future<Result<SystemConfig>> updateSystemConfig(SystemConfig config);
}
