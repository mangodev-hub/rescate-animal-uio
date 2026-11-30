import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/case_report.dart';
import '../repositories/cases_repository.dart';

/// RF02 (CA04): historial de reportes del usuario autenticado.
class GetMyReports implements UseCase<List<CaseReport>, NoParams> {
  const GetMyReports(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<List<CaseReport>>> call(NoParams params) =>
      _repository.getMyReports();
}
