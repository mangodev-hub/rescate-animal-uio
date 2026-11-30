import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/managed_account.dart';
import '../repositories/admin_repository.dart';

/// RF01: el administrador valida a un rescatista o fundación (PENDIENTE → ACTIVO),
/// habilitando su acceso al panel de rescate.
class VerifyAccount implements UseCase<String, ManagedAccount> {
  const VerifyAccount(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<String>> call(ManagedAccount account) async {
    if (!account.role.requiresVerification) {
      return const Err(
        ValidationFailure('Solo se verifican rescatistas y fundaciones.'),
      );
    }
    if (account.isVerified) {
      return const Err(ValidationFailure('La cuenta ya está verificada.'));
    }
    return _repository.setAccountStatus(account.id, AccountStatus.activo);
  }
}
