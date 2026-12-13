import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/cases_repository.dart';

/// HU11: asigna un caso abierto al rescatista verificado actual.
class AssignCase implements UseCase<String, String> {
  const AssignCase(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<String>> call(String reportId) {
    if (reportId.trim().isEmpty) {
      return Future.value(const Err(ValidationFailure('Reporte no válido.')));
    }
    return _repository.assignCase(reportId);
  }
}
