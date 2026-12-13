import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_event.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/delete_account.dart';
import '../../domain/usecases/login_user.dart';
import '../../domain/usecases/logout_user.dart';
import '../../domain/usecases/refresh_session.dart';
import '../../domain/usecases/register_user.dart';
import '../../domain/usecases/request_password_reset.dart';
import '../../domain/usecases/resend_confirmation_email.dart';
import '../../domain/usecases/reset_password.dart';
import '../../domain/usecases/restore_session.dart';
import '../../domain/usecases/social_login.dart';
import '../../domain/usecases/update_email.dart';
import '../../domain/usecases/watch_auth_events.dart';

/// Estado global de la sesión (RF01).
///
/// Solo ejecuta una acción de cuenta a la vez: un doble toque en «Ingresar» o
/// «Crear cuenta» no envía dos peticiones a Supabase.
class SessionController extends ChangeNotifier {
  SessionController({
    required this._loginUser,
    required this._registerUser,
    required this._socialLogin,
    required this._requestPasswordReset,
    required this._resendConfirmationEmail,
    required this._restoreSession,
    required this._logoutUser,
    required this._refreshSession,
    required this._resetPassword,
    required this._updateEmail,
    required this._deleteAccount,
    required this._watchAuthEvents,
  });

  final LoginUser _loginUser;
  final RegisterUser _registerUser;
  final SocialLogin _socialLogin;
  final RequestPasswordReset _requestPasswordReset;
  final ResendConfirmationEmail _resendConfirmationEmail;
  final RestoreSession _restoreSession;
  final LogoutUser _logoutUser;
  final RefreshSession _refreshSession;
  final ResetPassword _resetPassword;
  final UpdateEmail _updateEmail;
  final DeleteAccount _deleteAccount;
  final WatchAuthEvents _watchAuthEvents;

  AuthSession? _session;
  StreamSubscription<AuthEvent>? _events;
  bool _busy = false;
  bool _recoveryRequested = false;
  String? _authError;

  String? get token => _session?.token;
  AppUser? get user => _session?.user;
  bool get isLoggedIn => _session != null;
  String? get authError => _authError;

  /// Hay una acción de cuenta en curso.
  bool get busy => _busy;

  /// Se abrió el enlace de recuperación: la app debe pedir la nueva contraseña.
  bool get recoveryRequested => _recoveryRequested;

  /// Recupera la sesión al abrir la app y escucha los cambios externos.
  Future<void> restore() async {
    final result = await _restoreSession(const NoParams());
    _session = result.valueOrNull;
    _authError = result.failureOrNull?.message;
    _events ??= _watchAuthEvents().listen(_onAuthEvent);
    notifyListeners();
  }

  Future<void> _onAuthEvent(AuthEvent event) async {
    switch (event) {
      case AuthEvent.signedIn:
        // Ya la atiende la acción en curso, o es la sesión que ya tenemos.
        if (_busy || _session != null) return;
        final restored = await _restoreSession(const NoParams());
        restored.fold(
          (failure) {
            _authError = failure.message;
            notifyListeners();
          },
          (session) {
            if (session != null) {
              _session = session;
              _authError = null;
              notifyListeners();
            }
          },
        );
      case AuthEvent.signedOut:
        if (_session == null) return;
        _session = null;
        notifyListeners();
      case AuthEvent.passwordRecovery:
        _recoveryRequested = true;
        notifyListeners();
      case AuthEvent.userUpdated:
        if (_session != null && !_busy) await refresh();
    }
  }

  /// Sincroniza el rol/estado con el servidor (p. ej. tras ser verificado por el admin).
  /// Un 401 cierra la sesión; un fallo de red conserva la sesión local.
  Future<Result<String?>> refresh() async {
    if (_session == null) return const Ok(null);
    final result = await _refreshSession(const NoParams());
    switch (result) {
      case Ok(:final value):
        _session = value;
        notifyListeners();
        return Ok(
          value.user.isPendingVerification
              ? 'Tu cuenta sigue pendiente de verificación.'
              : 'Cuenta actualizada: ${value.user.isActive ? 'verificada' : value.user.status.api}.',
        );
      case Err(:final failure):
        if (failure is UnauthorizedFailure) await logout();
        return Err(failure);
    }
  }

  Future<Result<String?>> login(
    String email,
    String password, {
    required bool rememberMe,
  }) => _exclusive(() async {
    final result = await _loginUser(
      LoginParams(email: email, password: password, rememberMe: rememberMe),
    );
    return result.fold(Err.new, (session) {
      _session = session;
      return Ok(session.message ?? 'Sesión iniciada correctamente.');
    });
  });

  /// Si Supabase exige confirmar el correo, no hay sesión todavía: el mensaje
  /// indica revisar la bandeja de entrada.
  Future<Result<String?>> register(RegisterParams params) =>
      _exclusive(() async {
        final result = await _registerUser(params);
        return result.fold(Err.new, (outcome) {
          if (outcome.session != null) _session = outcome.session;
          return Ok(outcome.message);
        });
      });

  /// RF01: Google / Facebook. En la web la página va al proveedor y vuelve;
  /// en Android/iOS la sesión llega por el evento [AuthEvent.signedIn].
  Future<Result<String?>> socialLogin(SocialLoginParams params) =>
      _exclusive(() async => (await _socialLogin(params)).fold(
        Err.new,
        (_) => const Ok(null),
      ));

  Future<Result<String?>> resendConfirmation(String email) => _exclusive(
    () async => (await _resendConfirmationEmail(email)).fold(Err.new, Ok.new),
  );

  Future<Result<String?>> forgotPassword(String email) => _exclusive(
    () async => (await _requestPasswordReset(email)).fold(Err.new, Ok.new),
  );

  Future<Result<String?>> resetPassword(ResetPasswordParams params) =>
      _exclusive(() async {
        final result = await _resetPassword(params);
        if (result.isOk) _recoveryRequested = false;
        return result.fold(Err.new, Ok.new);
      });

  Future<Result<String?>> updateEmail(String email) => _exclusive(() async {
    final result = await _updateEmail(
      UpdateEmailParams(email: email, currentEmail: _session?.user.email),
    );
    return result.fold(Err.new, Ok.new);
  });

  Future<Result<String?>> deleteAccount() => _exclusive(() async {
    final result = await _deleteAccount(const NoParams());
    return result.fold(Err.new, (message) {
      _session = null;
      _recoveryRequested = false;
      _authError = null;
      return Ok(message);
    });
  });

  void dismissRecovery() {
    if (!_recoveryRequested) return;
    _recoveryRequested = false;
    notifyListeners();
  }

  Future<void> logout() async {
    await _logoutUser(const NoParams());
    _session = null;
    _authError = null;
    notifyListeners();
  }

  Future<Result<String?>> _exclusive(
    Future<Result<String?>> Function() action,
  ) async {
    // Una segunda petición mientras la primera sigue en curso se ignora.
    if (_busy) return const Ok(null);
    _busy = true;
    _authError = null;
    notifyListeners();
    try {
      return await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }
}
