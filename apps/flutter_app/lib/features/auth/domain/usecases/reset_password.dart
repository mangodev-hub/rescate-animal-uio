import '../../../../core/domain/validators.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class ResetPasswordParams {
  const ResetPasswordParams({
    required this.password,
    required this.confirmation,
  });

  final String password;
  final String confirmation;
}

/// RF01: elige una nueva contraseña tras abrir el enlace del correo de
/// recuperación (Supabase abre una sesión temporal con ese enlace).
class ResetPassword implements UseCase<String, ResetPasswordParams> {
  const ResetPassword(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<String>> call(ResetPasswordParams params) async {
    final policyError = passwordPolicyError(params.password);
    if (policyError != null) return Err(ValidationFailure(policyError));
    if (params.password != params.confirmation) {
      return const Err(ValidationFailure('Las contraseñas no coinciden.'));
    }
    return _repository.updatePassword(params.password);
  }
}
