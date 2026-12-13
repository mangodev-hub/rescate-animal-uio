import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';
import '../../../../core/domain/validators.dart';

class LoginParams {
  const LoginParams({
    required this.email,
    required this.password,
    this.rememberMe = false,
  });
  final String email;
  final String password;

  /// JWT de 30 días en lugar de 24 h.
  final bool rememberMe;
}

/// RF01: inicio de sesión local (email + contraseña).
class LoginUser implements UseCase<AuthSession, LoginParams> {
  const LoginUser(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<AuthSession>> call(LoginParams params) async {
    final email = params.email.trim();
    if (!emailPattern.hasMatch(email)) {
      return const Err(ValidationFailure('Ingresa un correo válido.'));
    }
    if (params.password.isEmpty) {
      return const Err(ValidationFailure('Ingresa tu contraseña.'));
    }
    return _repository.login(
      email: email,
      password: params.password,
      rememberMe: params.rememberMe,
    );
  }
}
