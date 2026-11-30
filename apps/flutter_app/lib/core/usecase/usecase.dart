import '../result/result.dart';

/// Contrato de todo caso de uso: una única operación de negocio.
abstract interface class UseCase<T, P> {
  Future<Result<T>> call(P params);
}

/// Parámetro vacío para casos de uso sin entrada.
final class NoParams {
  const NoParams();
}
