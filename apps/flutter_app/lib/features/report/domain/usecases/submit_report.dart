import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/created_report.dart';
import '../entities/report_draft.dart';
import '../repositories/report_repository.dart';

/// RF05 + RF07: exige la gravedad y registra el reporte, que recibe su código de seguimiento.
class SubmitReport implements UseCase<CreatedReport, ReportDraft> {
  const SubmitReport(this._repository);
  final ReportRepository _repository;

  static const missingSeverityMessage =
      'Indica cómo se ve el animal antes de enviar el reporte.';

  @override
  Future<Result<CreatedReport>> call(ReportDraft draft) async {
    if (draft.severity == null) {
      return const Err(ValidationFailure(missingSeverityMessage));
    }
    return _repository.submit(draft);
  }
}
