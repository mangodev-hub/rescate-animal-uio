import '../../../../core/error/exceptions.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_event.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/registration_outcome.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/supabase_auth_data_source.dart';

/// RF01: Supabase Auth guarda la identidad; el backend, el perfil con rol.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._supabase, this._remote, this._local);

  final SupabaseAuthDataSource _supabase;
  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  /// Perfil de la sesión vigente. Aplica el rol pendiente del login social y
  /// vincula los reportes de la sesión anónima anterior.
  Future<AuthSession> _loadSession({String? message}) async {
    final token = await _supabase.accessToken();
    if (token == null || !_supabase.hasRegisteredSession) {
      throw const ServerException(
        'Tu sesión expiró. Inicia sesión de nuevo.',
        statusCode: 401,
      );
    }
    var profile = await _remote.me();
    final pending = _local.readPendingSocial();
    if (!profile.user.profileCompleted) {
      profile = await _remote.completeProfile(
        role: pending?.role ?? UserRole.ciudadano,
        phone: pending?.phone,
        coverageZone: pending?.coverageZone,
      );
    }
    if (pending != null) {
      await _claim(pending.anonymousToken);
      await _local.clearPendingSocial();
    }
    await _local.saveUser(profile.user);
    return AuthSession(
      token: token,
      user: profile.user,
      message: message ?? profile.message,
    );
  }

  /// Vincular reportes anónimos es un extra: si falla, no se bloquea el login.
  Future<void> _claim(String? anonymousToken) async {
    if (anonymousToken == null) return;
    try {
      await _remote.claimAnonymousReports(anonymousToken);
    } catch (_) {}
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) => guard(() async {
    final anonymousToken = _supabase.anonymousAccessToken;
    await _supabase.signIn(email, password);
    await _local.startSession(rememberMe: rememberMe);
    final session = await _loadSession();
    await _claim(anonymousToken);
    return session;
  });

  @override
  Future<Result<RegistrationOutcome>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? phone,
    String? coverageZone,
  }) => guard(() async {
    final anonymousToken = _supabase.anonymousAccessToken;
    final created = await _supabase.signUp(
      email: email,
      password: password,
      // El trigger de Supabase crea el perfil con estos datos (nunca ADMIN).
      metadata: {
        'name': name,
        'role': role.api,
        'phone': ?phone,
        'coverage_zone': ?coverageZone,
      },
    );
    if (created == null) {
      return RegistrationOutcome(
        message:
            'Te enviamos un correo a $email. Abre el enlace para confirmar tu cuenta y luego inicia sesión.',
      );
    }
    await _local.startSession(rememberMe: true);
    final session = await _loadSession(
      message: role.requiresVerification
          ? 'Cuenta registrada en estado pendiente hasta su verificación.'
          : 'Cuenta registrada y activada exitosamente.',
    );
    await _claim(anonymousToken);
    return RegistrationOutcome(message: session.message!, session: session);
  });

  @override
  Future<Result<void>> startSocialLogin({
    required SocialProvider provider,
    required UserRole role,
    String? phone,
    String? coverageZone,
  }) => guard(() async {
    await _local.savePendingSocial(
      PendingSocialProfile(
        role: role,
        phone: phone,
        coverageZone: coverageZone,
        anonymousToken: _supabase.anonymousAccessToken,
      ),
    );
    await _local.startSession(rememberMe: true);
    await _supabase.signInWithProvider(provider);
  });

  @override
  Future<Result<String>> resendConfirmationEmail(String email) =>
      guard(() async {
        await _supabase.resendConfirmation(email);
        return 'Te reenviamos el correo de confirmación a $email.';
      });

  @override
  Future<Result<String>> requestPasswordReset(String email) => guard(() async {
    await _supabase.sendPasswordReset(email);
    // Misma respuesta exista o no la cuenta.
    return 'Si el correo está registrado, recibirás un enlace para restablecer tu contraseña. Revisa también la carpeta de spam.';
  });

  @override
  Future<Result<String>> updatePassword(String password) => guard(() async {
    await _supabase.updatePassword(password);
    return 'Tu contraseña se actualizó. Ya puedes usarla para iniciar sesión.';
  });

  @override
  Future<Result<String>> updateEmail(String email) => guard(() async {
    await _supabase.updateEmail(email);
    return 'Te enviamos un enlace de confirmación a $email. Ábrelo para completar el cambio de correo.';
  });

  @override
  Future<Result<String>> deleteAccount() => guard(() async {
    final message = await _remote.deleteAccount();
    await _supabase.signOut();
    await _local.clear();
    return message;
  });

  @override
  Future<Result<AuthSession?>> restoreSession() => guard(() async {
    if (!_supabase.hasRegisteredSession) return null;
    if (_local.sessionExpiredByPolicy()) {
      await _supabase.signOut();
      await _local.clear();
      return null;
    }
    try {
      return await _loadSession();
    } on NetworkException {
      // Sin conexión con el backend: se muestra el último perfil conocido.
      final cached = _local.readUser();
      final token = await _supabase.accessToken();
      if (cached == null || token == null) rethrow;
      return AuthSession(token: token, user: cached);
    } on ServerException catch (error) {
      if (error.statusCode == 401) {
        await _supabase.signOut();
        await _local.clear();
        return null;
      }
      rethrow;
    }
  });

  @override
  Future<Result<AuthSession>> refreshSession() =>
      guard(() => _loadSession());

  @override
  Future<Result<void>> logout() => guard(() async {
    await _supabase.signOut();
    await _local.clear();
  });

  @override
  Stream<AuthEvent> authEvents() => _supabase.events;
}
