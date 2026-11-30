import '../../../../core/domain/validators.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class SocialLoginParams {
  const SocialLoginParams({
    required this.provider,
    required this.role,
    this.phone,
    this.coverageZone,
  });

  final SocialProvider provider;

  /// Rol con el que se crea la cuenta si es la primera vez que ingresa.
  final UserRole role;
  final String? phone;
  final String? coverageZone;
}

/// RF01: inicio de sesión / registro con Google o Facebook mediante Supabase
/// Auth. El rol elegido se aplica solo la primera vez (luego no cambia).
class SocialLogin implements UseCase<void, SocialLoginParams> {
  const SocialLogin(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<void>> call(SocialLoginParams params) async {
    if (params.role == UserRole.admin) {
      return const Err(
        ValidationFailure('No es posible registrarse como administrador.'),
      );
    }
    final needsContact = params.role.requiresVerification;
    if (needsContact &&
        !hasValidContactDetails(params.phone, params.coverageZone)) {
      return const Err(ValidationFailure(contactDetailsRequiredMessage));
    }
    return _repository.startSocialLogin(
      provider: params.provider,
      role: params.role,
      phone: needsContact ? params.phone!.trim() : null,
      coverageZone: needsContact ? params.coverageZone!.trim() : null,
    );
  }
}
