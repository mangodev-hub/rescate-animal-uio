import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// RF01: trae del servidor el estado actual de la cuenta y un JWT nuevo.
/// Así un rescatista recién verificado accede al panel sin cerrar sesión.
class RefreshSession implements UseCase<AuthSession, NoParams> {
  const RefreshSession(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<AuthSession>> call(NoParams params) =>
      _repository.refreshSession();
}
