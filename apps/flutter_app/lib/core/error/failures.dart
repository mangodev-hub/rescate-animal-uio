import 'exceptions.dart';

/// Errores de negocio que el dominio y la presentación entienden.
sealed class Failure {
  const Failure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Error genérico devuelto por el servidor.
final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});
  final int? statusCode;
}

/// Sin conexión o tiempo de espera agotado.
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

/// 401: sesión inexistente o vencida.
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}

/// 403: p. ej. rescatista en PENDIENTE_VERIFICACION (RF01).
final class ForbiddenFailure extends Failure {
  const ForbiddenFailure(super.message);
}

/// 404: p. ej. código de seguimiento inexistente (RF08).
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Regla de negocio incumplida antes de llamar al servidor (formato de foto, gravedad…).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// GPS deshabilitado, permiso denegado o sin señal (RF04).
final class LocationFailure extends Failure {
  const LocationFailure(super.message);
}

final class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

/// RF01: la cuenta existe pero aún no confirmó su correo.
final class EmailNotConfirmedFailure extends Failure {
  const EmailNotConfirmedFailure(super.message);
}

/// Traduce excepciones de la capa de datos a fallos del dominio.
Failure mapExceptionToFailure(Object error) => switch (error) {
  ServerException(statusCode: 401, :final message) => UnauthorizedFailure(
    message,
  ),
  ServerException(statusCode: 403, :final message) => ForbiddenFailure(message),
  ServerException(statusCode: 404, :final message) => NotFoundFailure(message),
  ServerException(:final message, :final statusCode) => ServerFailure(
    message,
    statusCode: statusCode,
  ),
  NetworkException(:final message) => NetworkFailure(message),
  DeviceLocationException(:final message) => LocationFailure(message),
  CacheException(:final message) => CacheFailure(message),
  AuthServiceException(
    kind: AuthErrorKind.invalidCredentials,
    :final message,
  ) =>
    UnauthorizedFailure(message),
  AuthServiceException(kind: AuthErrorKind.emailNotConfirmed, :final message) =>
    EmailNotConfirmedFailure(message),
  AuthServiceException(kind: AuthErrorKind.rateLimited, :final message) =>
    ServerFailure(message, statusCode: 429),
  AuthServiceException(:final message) => ServerFailure(message),
  _ => const ServerFailure('Ocurrió un error inesperado.'),
};
