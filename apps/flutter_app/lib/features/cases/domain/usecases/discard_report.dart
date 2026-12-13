import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/cases_repository.dart';

/// RF03: el rescatista verificado descarta un reporte que no muestra un animal.
class DiscardReport implements UseCase<String, String> {
  const DiscardReport(this._repository);
  final CasesRepository _repository;

  static const notAnAnimal = 'no es un animal';

  @override
  Future<Result<String>> call(String reportId) =>
      _repository.discardReport(reportId, notAnAnimal);
}
