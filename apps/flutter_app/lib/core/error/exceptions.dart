/// Excepciones de la capa de datos. Nunca cruzan hacia el dominio:
/// los repositorios las traducen a `Failure` con [mapExceptionToFailure].
library;

class ServerException implements Exception {
  const ServerException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class NetworkException implements Exception {
  const NetworkException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Tipos de error de Supabase Auth que la app trata de forma distinta (RF01).
enum AuthErrorKind { invalidCredentials, emailNotConfirmed, rateLimited, other }

/// Error de Supabase Auth ya traducido al español.
class AuthServiceException implements Exception {
  const AuthServiceException(this.message, {this.kind = AuthErrorKind.other});
  final String message;
  final AuthErrorKind kind;
  @override
  String toString() => message;
}

class CacheException implements Exception {
  const CacheException(this.message);
  final String message;
  @override
  String toString() => message;
}
