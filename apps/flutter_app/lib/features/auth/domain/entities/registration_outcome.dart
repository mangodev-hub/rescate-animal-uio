import 'auth_session.dart';

/// RF01: resultado del registro con correo. Con la verificación de correo
/// activa no hay sesión hasta que la persona abre el enlace del correo.
class RegistrationOutcome {
  const RegistrationOutcome({required this.message, this.session});

  final String message;

  /// `null` mientras el correo no esté confirmado.
  final AuthSession? session;

  bool get needsEmailConfirmation => session == null;
}
