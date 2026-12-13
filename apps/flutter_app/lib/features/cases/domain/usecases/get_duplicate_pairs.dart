import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/duplicate_pair.dart';
import '../repositories/cases_repository.dart';

/// HU10: consulta los pares de reportes que podrían ser el mismo animal.
class GetDuplicatePairs implements UseCase<List<DuplicatePair>, NoParams> {
  const GetDuplicatePairs(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<List<DuplicatePair>>> call(NoParams params) =>
      _repository.getDuplicatePairs();
}
