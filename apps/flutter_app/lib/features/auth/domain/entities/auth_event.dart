/// Cambios de sesión que ocurren fuera de una acción del usuario en pantalla:
/// volver de Google/Facebook, abrir el enlace de confirmación o de recuperación
/// del correo, o que la sesión expire.
enum AuthEvent {
  /// Hay una sesión nueva (no anónima).
  signedIn,

  /// La sesión terminó.
  signedOut,

  /// Se abrió el enlace de «¿Olvidaste tu contraseña?»: toca elegir una nueva.
  passwordRecovery,

  /// Los datos de la cuenta cambiaron (p. ej. tras confirmar un nuevo correo).
  userUpdated,
}
