import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/cases_repository.dart';

class AddCaseNoteParams {
  const AddCaseNoteParams({required this.reportId, required this.note});

  final String reportId;
  final String note;
}

/// HU11: registra una nota inmutable en la bitácora del caso sin alterar el estado.
class AddCaseNote implements UseCase<String, AddCaseNoteParams> {
  const AddCaseNote(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<String>> call(AddCaseNoteParams params) {
    final clean = params.note.trim();
    if (clean.length < 3) {
      return Future.value(
        const Err(
          ValidationFailure('Escribe una nota de al menos 3 caracteres.'),
        ),
      );
    }
    return _repository.addCaseNote(params.reportId, clean);
  }
}
