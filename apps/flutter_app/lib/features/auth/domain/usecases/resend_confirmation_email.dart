import '../../../../core/domain/validators.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// RF01: vuelve a enviar el correo de verificación de la cuenta.
class ResendConfirmationEmail implements UseCase<String, String> {
  const ResendConfirmationEmail(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<String>> call(String email) async {
    final value = email.trim();
    if (!emailPattern.hasMatch(value)) {
      return const Err(ValidationFailure('Ingresa un correo válido.'));
    }
    return _repository.resendConfirmationEmail(value);
  }
}
