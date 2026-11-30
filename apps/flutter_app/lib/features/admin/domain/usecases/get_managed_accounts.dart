import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/managed_account.dart';
import '../repositories/admin_repository.dart';

/// RF01: cuentas de rescatistas y fundaciones para revisar.
class GetManagedAccounts
    implements UseCase<List<ManagedAccount>, AccountFilter> {
  const GetManagedAccounts(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<List<ManagedAccount>>> call(AccountFilter filter) =>
      _repository.getAccounts(filter);
}
