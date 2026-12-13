import '../../../../core/domain/validators.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_user.dart';
import '../entities/registration_outcome.dart';
import '../repositories/auth_repository.dart';

class RegisterParams {
  const RegisterParams({
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    this.phone,
    this.coverageZone,
  });

  final String name;
  final String email;
  final String password;
  final UserRole role;
  final String? phone;
  final String? coverageZone;
}

/// RF01: registro con rol. Rescatistas y fundaciones exigen teléfono y zona de
/// atención. La cuenta queda activa al confirmar el correo.
class RegisterUser implements UseCase<RegistrationOutcome, RegisterParams> {
  const RegisterUser(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<RegistrationOutcome>> call(RegisterParams params) async {
    final name = params.name.trim();
    final email = params.email.trim();
    final phone = params.phone?.trim() ?? '';
    final zone = params.coverageZone?.trim() ?? '';

    if (name.length < 3) {
      return const Err(ValidationFailure('Ingresa tu nombre.'));
    }
    if (!emailPattern.hasMatch(email)) {
      return const Err(ValidationFailure('Ingresa un correo válido.'));
    }
    final policyError = passwordPolicyError(params.password);
    if (policyError != null) return Err(ValidationFailure(policyError));
    if (params.role == UserRole.admin) {
      return const Err(
        ValidationFailure('No es posible registrarse como administrador.'),
      );
    }
    if (params.role.requiresVerification &&
        !hasValidContactDetails(phone, zone)) {
      return const Err(ValidationFailure(contactDetailsRequiredMessage));
    }

    return _repository.register(
      name: name,
      email: email,
      password: params.password,
      role: params.role,
      phone: params.role.requiresVerification ? phone : null,
      coverageZone: params.role.requiresVerification ? zone : null,
    );
  }
}
