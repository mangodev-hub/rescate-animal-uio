import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/system_config.dart';
import '../repositories/admin_repository.dart';

/// HU12: consulta los parámetros configurables de duplicados y priorización.
class GetSystemConfig implements UseCase<SystemConfig, NoParams> {
  const GetSystemConfig(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<SystemConfig>> call(NoParams params) =>
      _repository.getSystemConfig();
}
