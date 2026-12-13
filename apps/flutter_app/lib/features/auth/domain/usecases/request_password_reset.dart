import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';
import '../../../../core/domain/validators.dart';

/// RF01: solicitud de recuperación de contraseña.
class RequestPasswordReset implements UseCase<String, String> {
  const RequestPasswordReset(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<String>> call(String email) async {
    final value = email.trim();
    if (!emailPattern.hasMatch(value)) {
      return const Err(ValidationFailure('Ingresa un correo válido.'));
    }
    return _repository.requestPasswordReset(value);
  }
}
