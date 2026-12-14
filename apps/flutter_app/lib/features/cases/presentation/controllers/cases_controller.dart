import 'package:flutter/foundation.dart';

import '../../../../core/domain/report_enums.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../report/domain/usecases/detect_current_location.dart';
import '../../domain/entities/case_report.dart';
import '../../domain/entities/duplicate_pair.dart';
import '../../domain/usecases/add_case_note.dart';
import '../../domain/usecases/assign_case.dart';
import '../../domain/usecases/discard_report.dart';
import '../../domain/usecases/dismiss_duplicate_pair.dart';
import '../../domain/usecases/get_duplicate_pairs.dart';
import '../../domain/usecases/get_my_reports.dart';
import '../../domain/usecases/get_rescuer_reports.dart';
import '../../domain/usecases/merge_duplicate_reports.dart';
import '../../domain/usecases/update_case_status.dart';

/// Estado de una lista de casos: «Mis casos» o «Panel de rescate» (HU09–HU11).
class CasesController extends ChangeNotifier {
  CasesController({
    required this.rescuerPanel,
    required this._getMyReports,
    required this._getRescuerReports,
    required this._assignCase,
    required this._addCaseNote,
    required this._discardReport,
    required this._updateCaseStatus,
    required this._getDuplicatePairs,
    required this._mergeDuplicateReports,
    required this._dismissDuplicatePair,
    this._detectCurrentLocation,
  });

  final bool rescuerPanel;
  final GetMyReports _getMyReports;
  final GetRescuerReports _getRescuerReports;
  final AssignCase _assignCase;
  final AddCaseNote _addCaseNote;
  final DiscardReport _discardReport;
  final UpdateCaseStatus _updateCaseStatus;
  final GetDuplicatePairs _getDuplicatePairs;
  final MergeDuplicateReports _mergeDuplicateReports;
  final DismissDuplicatePair _dismissDuplicatePair;
  final DetectCurrentLocation? _detectCurrentLocation;

  /// HU09: el panel abre mostrando alertas activas ordenadas por prioridad.
  RescuerFilter filter = RescuerFilter.porPrioridad;
  List<CaseReport> reports = const [];
  List<DuplicatePair> duplicatePairs = const [];
  bool loading = true;
  Failure? failure;
  double? _lastLat;
  double? _lastLng;

  Future<void> _refreshRescuerCoords() async {
    if (_detectCurrentLocation == null ||
        (_lastLat != null && _lastLng != null)) {
      return;
    }
    try {
      final result = await _detectCurrentLocation(const NoParams());
      result.fold((_) {}, (point) {
        _lastLat = point.latitude;
        _lastLng = point.longitude;
      });
    } catch (_) {
      // Sin GPS, el backend usa distancia neutra en la fórmula multicriterio.
    }
  }

  Future<void> load() async {
    loading = true;
    failure = null;
    notifyListeners();

    if (!rescuerPanel) {
      final result = await _getMyReports(const NoParams());
      loading = false;
      result.fold((f) {
        failure = f;
        reports = const [];
      }, (value) => reports = value);
      notifyListeners();
      return;
    }

    if (filter == RescuerFilter.posiblesDuplicados) {
      final result = await _getDuplicatePairs(const NoParams());
      loading = false;
      result.fold((f) {
        failure = f;
        duplicatePairs = const [];
      }, (value) => duplicatePairs = value);
      notifyListeners();
      return;
    }

    await _refreshRescuerCoords();
    final result = await _getRescuerReports(
      GetRescuerReportsParams(filter: filter, lat: _lastLat, lng: _lastLng),
    );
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

  Future<Result<String>> assign(String reportId) =>
      _afterAction(_assignCase(reportId));

  Future<Result<String>> addNote(String reportId, String note) => _afterAction(
    _addCaseNote(AddCaseNoteParams(reportId: reportId, note: note)),
  );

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

  Future<Result<String>> mergePair({
    required String duplicateId,
    required String targetId,
  }) => _afterAction(
    _mergeDuplicateReports(
      MergeDuplicateParams(duplicateId: duplicateId, targetId: targetId),
    ),
  );

  Future<Result<String>> dismissPair({
    required String reportAId,
    required String reportBId,
  }) => _afterAction(
    _dismissDuplicatePair(
      DismissDuplicateParams(reportAId: reportAId, reportBId: reportBId),
    ),
  );

  Future<Result<String>> _afterAction(Future<Result<String>> action) async {
    final result = await action;
    if (result.isOk) await load();
    return result;
  }
}
