import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../../core/config/app_config.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/access_token_provider.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_event.dart';
import 'browser_redirect.dart';

/// RF01: identidad con Supabase Auth (correo + contraseña con verificación del
/// correo, Google/Facebook, recuperación de contraseña y sesiones anónimas).
///
/// Traduce los errores de Supabase a [AuthServiceException] en español.
class SupabaseAuthDataSource implements AccessTokenProvider {
  SupabaseAuthDataSource(this._auth);

  final sb.GoTrueClient _auth;

  /// Una sola petición de sesión anónima aunque varias pantallas la pidan a la vez.
  Future<void>? _anonymousSignIn;

  sb.Session? get _session => _auth.currentSession;

  /// Hay una sesión de una cuenta registrada (no anónima).
  bool get hasRegisteredSession =>
      _session != null && !_session!.user.isAnonymous;

  /// Token de la sesión anónima actual, para vincular sus reportes al iniciar sesión.
  String? get anonymousAccessToken {
    final session = _session;
    return session != null && session.user.isAnonymous
        ? session.accessToken
        : null;
  }

  @override
  Future<String?> accessToken() async {
    final session = _session;
    if (session == null) return null;
    if (!session.isExpired) return session.accessToken;
    try {
      // gotrue comparte una sola renovación entre llamadas simultáneas.
      return (await _auth.refreshSession()).session?.accessToken;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> ensureSession() {
    if (_session != null) return Future.value();
    return _anonymousSignIn ??= _signInAnonymously().whenComplete(
      () => _anonymousSignIn = null,
    );
  }

  Future<void> _signInAnonymously() async {
    try {
      await _auth.signInAnonymously();
    } catch (error) {
      // Sin sesión anónima (p. ej. deshabilitada en Supabase) el reporte sigue
      // funcionando: el backend lo atribuye por IP.
      debugPrint('No se pudo abrir la sesión anónima: $error');
    }
  }

  Future<void> signIn(String email, String password) =>
      _call(() => _auth.signInWithPassword(email: email, password: password));

  /// Devuelve la sesión, o `null` si Supabase exige confirmar el correo.
  Future<sb.Session?> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> metadata,
  }) async {
    final response = await _call(
      () => _auth.signUp(
        email: email,
        password: password,
        data: metadata,
        emailRedirectTo: AppConfig.emailRedirect('/cuenta'),
      ),
    );
    // Con la confirmación activa, Supabase no revela si el correo ya existía:
    // devuelve un usuario sin identidades.
    if (response.session == null &&
        (response.user?.identities?.isEmpty ?? false)) {
      throw const AuthServiceException(
        'Este correo ya está registrado. Inicia sesión o recupera tu contraseña.',
      );
    }
    return response.session;
  }

  Future<void> signInWithProvider(SocialProvider provider) async {
    final oauthProvider = provider == SocialProvider.google
        ? sb.OAuthProvider.google
        : sb.OAuthProvider.facebook;
    if (kIsWeb) {
      final res = await _call(
        () => _auth.getOAuthSignInUrl(
          provider: oauthProvider,
          redirectTo: AppConfig.oauthRedirect,
        ),
      );
      if (!navigateBrowser(res.url)) {
        throw const AuthServiceException(
          'No se pudo abrir la ventana de inicio de sesión.',
        );
      }
      return;
    }
    final launched = await _call(
      () => _auth.signInWithOAuth(
        oauthProvider,
        redirectTo: AppConfig.oauthRedirect,
        authScreenLaunchMode: sb.LaunchMode.externalApplication,
      ),
    );
    if (!launched) {
      throw const AuthServiceException(
        'No se pudo abrir la ventana de inicio de sesión.',
      );
    }
  }

  Future<void> resendConfirmation(String email) => _call(
    () => _auth.resend(
      type: sb.OtpType.signup,
      email: email,
      emailRedirectTo: AppConfig.emailRedirect('/cuenta'),
    ),
  );

  Future<void> sendPasswordReset(String email) => _call(
    () => _auth.resetPasswordForEmail(
      email,
      redirectTo: AppConfig.emailRedirect('/restablecer'),
    ),
  );

  Future<void> updatePassword(String password) {
    if (_session == null || _session!.user.isAnonymous) {
      throw const AuthServiceException(
        'Tu sesión expiró o no es válida. Inicia sesión de nuevo o solicita un enlace de recuperación.',
      );
    }
    return _call(() => _auth.updateUser(sb.UserAttributes(password: password)));
  }

  Future<void> updateEmail(String email) {
    if (_session == null || _session!.user.isAnonymous) {
      throw const AuthServiceException(
        'Tu sesión expiró o no es válida. Inicia sesión de nuevo.',
      );
    }
    return _call(
      () => _auth.updateUser(
        sb.UserAttributes(email: email),
        emailRedirectTo: AppConfig.emailRedirect('/cuenta'),
      ),
    );
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Sin red la sesión local igual se elimina.
    }
  }

  /// Eventos que la app debe atender aunque no los haya pedido en pantalla.
  Stream<AuthEvent> get events => _auth.onAuthStateChange
      .handleError((Object error) {
        // Enlace del correo vencido o ya usado: se ignora y se sigue sin sesión.
        debugPrint('Error al procesar el enlace de autenticación: $error');
      })
      .expand<AuthEvent>((state) {
        final registered =
            state.session != null && !state.session!.user.isAnonymous;
        return switch (state.event) {
          sb.AuthChangeEvent.signedIn when registered => const [
            AuthEvent.signedIn,
          ],
          sb.AuthChangeEvent.userUpdated when registered => const [
            AuthEvent.userUpdated,
          ],
          sb.AuthChangeEvent.passwordRecovery => const [
            AuthEvent.passwordRecovery,
          ],
          sb.AuthChangeEvent.signedOut => const [AuthEvent.signedOut],
          _ => const <AuthEvent>[],
        };
      });

  Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on sb.AuthRetryableFetchException {
      throw const NetworkException(
        'No hay conexión con el servicio de cuentas. Revisa tu internet e intenta de nuevo.',
      );
    } on sb.AuthException catch (error) {
      throw _translate(error);
    }
  }

  static AuthServiceException _translate(sb.AuthException error) {
    final code = error.code ?? '';
    final message = error.message.toLowerCase();
    if (code == 'invalid_credentials' || message.contains('invalid login')) {
      return const AuthServiceException(
        'Correo o contraseña incorrectos.',
        kind: AuthErrorKind.invalidCredentials,
      );
    }
    if (code == 'email_not_confirmed' || message.contains('not confirmed')) {
      return const AuthServiceException(
        'Confirma tu correo antes de iniciar sesión. Revisa tu bandeja de entrada y la carpeta de spam.',
        kind: AuthErrorKind.emailNotConfirmed,
      );
    }
    if (error.statusCode == '429' || code.startsWith('over_')) {
      return const AuthServiceException(
        'Demasiados intentos en poco tiempo. Espera unos minutos e inténtalo de nuevo.',
        kind: AuthErrorKind.rateLimited,
      );
    }
    final text = switch (code) {
      'user_already_exists' || 'email_exists' => 'Este correo ya está registrado. Inicia sesión o recupera tu contraseña.',
      'weak_password' => 'La contraseña es muy débil. Usa al menos 8 caracteres combinando letras y números.',
      'same_password' => 'La nueva contraseña debe ser distinta a la anterior.',
      'same_email' => 'El nuevo correo debe ser distinto al actual.',
      'reauthentication_needed' =>
        'Por seguridad, cierra sesión, vuelve a ingresar e intenta de nuevo.',
      'email_address_invalid' => 'Ingresa un correo válido.',
      'otp_expired' || 'flow_state_expired' =>
        'El enlace expiró o ya se usó. Solicita uno nuevo.',
      'signup_disabled' => 'El registro está deshabilitado por el momento.',
      'provider_disabled' || 'oauth_provider_not_supported' =>
        'Ese método de inicio de sesión no está habilitado.',
      'session_not_found' ||
      'refresh_token_not_found' => 'Tu sesión expiró. Inicia sesión de nuevo.',
      _ => null,
    };
    if (text == null) debugPrint('Supabase Auth: $error');
    return AuthServiceException(
      text ?? 'No se pudo completar la operación con el servicio de cuentas. Intenta de nuevo.',
    );
  }
}
