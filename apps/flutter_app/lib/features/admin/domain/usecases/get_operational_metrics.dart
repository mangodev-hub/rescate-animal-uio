import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/operational_metrics.dart';
import '../repositories/admin_repository.dart';

/// HU12: obtiene los indicadores operativos desde PostgreSQL.
class GetOperationalMetrics implements UseCase<OperationalMetrics, NoParams> {
  const GetOperationalMetrics(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<OperationalMetrics>> call(NoParams params) =>
      _repository.getOperationalMetrics();
}
