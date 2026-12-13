import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// RF01: da de baja definitivamente la cuenta del usuario autenticado.
class DeleteAccount implements UseCase<String, NoParams> {
  const DeleteAccount(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<String>> call(NoParams params) => _repository.deleteAccount();
}
