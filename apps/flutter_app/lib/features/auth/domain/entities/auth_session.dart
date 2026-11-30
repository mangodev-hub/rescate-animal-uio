import 'app_user.dart';

/// Sesión autenticada: JWT de Supabase Auth + perfil de la app.
class AuthSession {
  const AuthSession({required this.token, required this.user, this.message});

  final String token;
  final AppUser user;

  /// Mensaje informativo (p. ej. «cuenta pendiente de verificación»).
  final String? message;
}
