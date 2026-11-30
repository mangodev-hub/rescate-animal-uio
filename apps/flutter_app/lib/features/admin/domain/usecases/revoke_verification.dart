import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/managed_account.dart';
import '../repositories/admin_repository.dart';

/// RF01: retira la verificación (ACTIVO → PENDIENTE); la cuenta vuelve a recibir 403 en el panel.
class RevokeVerification implements UseCase<String, ManagedAccount> {
  const RevokeVerification(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<String>> call(ManagedAccount account) async {
    if (!account.isVerified) {
      return const Err(
        ValidationFailure('La cuenta ya está pendiente de verificación.'),
      );
    }
    return _repository.setAccountStatus(
      account.id,
      AccountStatus.pendienteVerificacion,
    );
  }
}
