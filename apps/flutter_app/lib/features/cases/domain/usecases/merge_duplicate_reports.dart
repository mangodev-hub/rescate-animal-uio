import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/cases_repository.dart';

class MergeDuplicateParams {
  const MergeDuplicateParams({
    required this.duplicateId,
    required this.targetId,
  });

  final String duplicateId;
  final String targetId;
}

/// HU10: consolida un reporte duplicado dentro del caso principal.
class MergeDuplicateReports implements UseCase<String, MergeDuplicateParams> {
  const MergeDuplicateReports(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<String>> call(MergeDuplicateParams params) {
    if (params.duplicateId == params.targetId) {
      return Future.value(
        const Err(ValidationFailure('Selecciona dos reportes distintos.')),
      );
    }
    return _repository.mergeDuplicateReports(
      duplicateId: params.duplicateId,
      targetId: params.targetId,
    );
  }
}
