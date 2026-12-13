import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/cases_repository.dart';

class DismissDuplicateParams {
  const DismissDuplicateParams({
    required this.reportAId,
    required this.reportBId,
  });

  final String reportAId;
  final String reportBId;
}

/// HU10: marca un par sugerido como «Son distintos».
class DismissDuplicatePair implements UseCase<String, DismissDuplicateParams> {
  const DismissDuplicatePair(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<String>> call(DismissDuplicateParams params) {
    if (params.reportAId == params.reportBId) {
      return Future.value(
        const Err(ValidationFailure('Los reportes deben ser distintos.')),
      );
    }
    return _repository.dismissDuplicatePair(params.reportAId, params.reportBId);
  }
}
