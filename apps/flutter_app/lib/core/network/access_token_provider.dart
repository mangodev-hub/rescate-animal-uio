/// Fuente del access token de Supabase Auth para las llamadas al backend.
///
/// La implementa la capa de datos de autenticación; el cliente HTTP y los
/// repositorios dependen solo de esta interfaz.
abstract interface class AccessTokenProvider {
  /// Token vigente (se renueva si está por vencer), o `null` sin sesión.
  Future<String?> accessToken();

  /// RF02: garantiza una sesión para reportar. Si no hay ninguna, abre una
  /// sesión anónima de Supabase. Si eso falla, se sigue sin sesión.
  Future<void> ensureSession();
}
