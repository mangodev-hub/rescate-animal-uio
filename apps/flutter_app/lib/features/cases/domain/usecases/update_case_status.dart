import '../../../../core/domain/report_enums.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/cases_repository.dart';

class UpdateCaseStatusParams {
  const UpdateCaseStatusParams({
    required this.reportId,
    required this.status,
    this.note,
    this.currentStatus,
  });
  final String reportId;
  final CaseStep status;

  /// Estado actual del caso, si se conoce, para validar que solo avance.
  final String? currentStatus;

  /// Nota pública visible en la consulta por código (RF08).
  final String? note;
}

/// RF08: el rescatista avanza el caso (En ruta → Rescatado → Cerrado).
class UpdateCaseStatus implements UseCase<String, UpdateCaseStatusParams> {
  const UpdateCaseStatus(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<String>> call(UpdateCaseStatusParams params) async {
    if (params.status == CaseStep.reportado) {
      return const Err(
        ValidationFailure('Elige En ruta, Rescatado o Cerrado.'),
      );
    }
    final current = params.currentStatus;
    if (current != null && !nextCaseSteps(current).contains(params.status)) {
      return const Err(
        ValidationFailure(
          'El caso solo puede avanzar a un estado posterior y no se reabre una vez cerrado.',
        ),
      );
    }
    final note = params.note?.trim();
    if (note != null && note.length > 500) {
      return const Err(
        ValidationFailure('La nota puede tener hasta 500 caracteres.'),
      );
    }
    return _repository.updateCaseStatus(
      params.reportId,
      params.status,
      note == null || note.isEmpty ? null : note,
    );
  }
}
