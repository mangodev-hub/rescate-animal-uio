import '../../../../core/result/result.dart';
import '../entities/app_user.dart';
import '../entities/auth_event.dart';
import '../entities/auth_session.dart';
import '../entities/registration_outcome.dart';

/// Contrato de autenticación (RF01). Lo implementa la capa de datos sobre
/// Supabase Auth (identidad) y el backend (perfil con rol).
abstract interface class AuthRepository {
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    required bool rememberMe,
  });

  /// Crea la cuenta; Supabase envía el correo de confirmación.
  Future<Result<RegistrationOutcome>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? phone,
    String? coverageZone,
  });

  /// Abre Google o Facebook. La sesión llega después por [authEvents]
  /// (en la web la página se recarga al volver del proveedor).
  Future<Result<void>> startSocialLogin({
    required SocialProvider provider,
    required UserRole role,
    String? phone,
    String? coverageZone,
  });

  Future<Result<String>> resendConfirmationEmail(String email);

  Future<Result<String>> requestPasswordReset(String email);

  /// Cambia la contraseña con la sesión abierta por el enlace del correo.
  Future<Result<String>> updatePassword(String password);

  /// Solicita cambiar el correo de la cuenta (Supabase envía confirmación).
  Future<Result<String>> updateEmail(String email);

  /// Elimina definitivamente la cuenta y cierra la sesión.
  Future<Result<String>> deleteAccount();

  /// Sesión vigente (no anónima) con su perfil, o `null` si no hay.
  Future<Result<AuthSession?>> restoreSession();

  /// Estado actual de la cuenta (`GET /api/v1/auth/me`).
  Future<Result<AuthSession>> refreshSession();

  Future<Result<void>> logout();

  Stream<AuthEvent> authEvents();
}
