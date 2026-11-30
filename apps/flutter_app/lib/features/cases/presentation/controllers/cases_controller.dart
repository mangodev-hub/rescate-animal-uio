import 'package:flutter/foundation.dart';

import '../../../../core/domain/report_enums.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/case_report.dart';
import '../../domain/usecases/discard_report.dart';
import '../../domain/usecases/get_my_reports.dart';
import '../../domain/usecases/get_rescuer_reports.dart';
import '../../domain/usecases/update_case_status.dart';

/// Estado de una lista de casos: «Mis casos» o «Panel de rescate».
class CasesController extends ChangeNotifier {
  CasesController({
    required this.rescuerPanel,
    required this._getMyReports,
    required this._getRescuerReports,
    required this._discardReport,
    required this._updateCaseStatus,
  });

  final bool rescuerPanel;
  final GetMyReports _getMyReports;
  final GetRescuerReports _getRescuerReports;
  final DiscardReport _discardReport;
  final UpdateCaseStatus _updateCaseStatus;

  /// RF03: el panel abre filtrando los reportes «por verificar».
  RescuerFilter filter = RescuerFilter.porVerificar;
  List<CaseReport> reports = const [];
  bool loading = true;
  Failure? failure;

  Future<void> load() async {
    loading = true;
    failure = null;
    notifyListeners();

    final result = rescuerPanel
        ? await _getRescuerReports(filter)
        : await _getMyReports(const NoParams());
    loading = false;
    result.fold((f) {
      failure = f;
      reports = const [];
    }, (value) => reports = value);
    notifyListeners();
  }

  Future<void> changeFilter(RescuerFilter value) async {
    filter = value;
    await load();
  }

  /// Devuelve el mensaje a mostrar y recarga la lista si tuvo éxito.
  Future<Result<String>> discard(String reportId) =>
      _afterAction(_discardReport(reportId));

  Future<Result<String>> updateStatus(
    String reportId,
    CaseStep status,
    String? note, {
    String? currentStatus,
  }) => _afterAction(
    _updateCaseStatus(
      UpdateCaseStatusParams(
        reportId: reportId,
        status: status,
        note: note,
        currentStatus: currentStatus,
      ),
    ),
  );

  Future<Result<String>> _afterAction(Future<Result<String>> action) async {
    final result = await action;
    if (result.isOk) await load();
    return result;
  }
}
