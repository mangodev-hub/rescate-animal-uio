import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../entities/managed_account.dart';
import '../repositories/admin_repository.dart';

class UpdateAccountRoleParams {
  const UpdateAccountRoleParams({required this.account, required this.role});

  final ManagedAccount account;
  final UserRole role;
}

/// HU13: cambia el rol de un usuario registrado desde el panel de administración.
class UpdateAccountRole implements UseCase<String, UpdateAccountRoleParams> {
  const UpdateAccountRole(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<String>> call(UpdateAccountRoleParams params) {
    if (params.account.role == params.role) {
      return Future.value(
        const Err(ValidationFailure('El usuario ya tiene ese rol asignado.')),
      );
    }
    return _repository.updateAccountRole(params.account.id, params.role);
  }
}
