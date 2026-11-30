import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/case_report.dart';
import '../repositories/cases_repository.dart';

/// RF01 + RF03: bandeja del rescatista verificado, ordenada por prioridad en el servidor.
class GetRescuerReports implements UseCase<List<CaseReport>, RescuerFilter> {
  const GetRescuerReports(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<List<CaseReport>>> call(RescuerFilter filter) =>
      _repository.getRescuerReports(filter);
}
