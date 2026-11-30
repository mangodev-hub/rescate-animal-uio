import '../entities/auth_event.dart';
import '../repositories/auth_repository.dart';

/// RF01: cambios de sesión que llegan sin una acción en pantalla (volver de
/// Google/Facebook, enlaces del correo, sesión vencida).
class WatchAuthEvents {
  const WatchAuthEvents(this._repository);
  final AuthRepository _repository;

  Stream<AuthEvent> call() => _repository.authEvents();
}
