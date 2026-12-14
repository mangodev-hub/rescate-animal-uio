import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/system_config.dart';
import '../repositories/admin_repository.dart';

/// HU12: valida y guarda los umbrales de duplicados y pesos multicriterio.
class UpdateSystemConfig implements UseCase<SystemConfig, SystemConfig> {
  const UpdateSystemConfig(this._repository);
  final AdminRepository _repository;

  @override
  Future<Result<SystemConfig>> call(SystemConfig params) {
    if (params.duplicateRadiusMeters < 20 ||
        params.duplicateRadiusMeters > 10000) {
      return Future.value(
        const Err(
          ValidationFailure('El radio debe estar entre 20 y 10 000 metros.'),
        ),
      );
    }
    if (params.duplicateWindowMinutes < 5 ||
        params.duplicateWindowMinutes > 43200) {
      return Future.value(
        const Err(
          ValidationFailure(
            'La ventana de tiempo debe estar entre 5 y 43 200 min.',
          ),
        ),
      );
    }
    if (params.duplicateMinTextSimilarity < 0 ||
        params.duplicateMinTextSimilarity > 1) {
      return Future.value(
        const Err(
          ValidationFailure('El umbral de similitud debe estar entre 0 y 1.'),
        ),
      );
    }
    if (params.weightSeverity < 0 ||
        params.weightAge < 0 ||
        params.weightDistance < 0 ||
        (params.weightSeverity + params.weightAge + params.weightDistance) <=
            0) {
      return Future.value(
        const Err(
          ValidationFailure(
            'Al menos un peso de priorización debe ser mayor que 0.',
          ),
        ),
      );
    }
    return _repository.updateSystemConfig(params);
  }
}
