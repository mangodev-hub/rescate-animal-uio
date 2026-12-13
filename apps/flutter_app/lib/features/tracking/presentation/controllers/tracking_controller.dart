import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/report_ui.dart';
import '../../domain/entities/tracking_info.dart';
import '../../domain/usecases/get_case_status.dart';

/// Estado de la pantalla de consulta por código (RF08).
///
/// CA03 «reflejo inmediato»: mientras el caso siga abierto y la pantalla esté
/// visible, vuelve a consultar cada [refreshInterval]. Se detiene cuando el caso
/// se cierra, cuando la app pasa a segundo plano o cuando se cambia de pestaña.
class TrackingController extends ChangeNotifier {
  TrackingController(
    this._getCaseStatus, {
    this.refreshInterval = const Duration(seconds: 20),
  });

  final GetCaseStatus _getCaseStatus;
  final Duration refreshInterval;

  TrackingInfo? info;
  Failure? failure;
  bool loading = false;

  /// Momento de la última consulta exitosa.
  DateTime? lastUpdated;

  /// Fallo de un refresco en segundo plano: se conserva la última información.
  Failure? refreshFailure;

  /// Mensaje breve cuando un refresco trae un cambio de estado o una nota nueva.
  String? changeMessage;

  String? _code;
  Timer? _timer;
  bool _paused = false;
  bool _inFlight = false;
  int _requestId = 0;

  /// `true` mientras el refresco automático está programado.
  bool get autoRefreshActive => _timer != null;

  Future<void> load(String code, {bool silent = false}) async {
    if (code != _code) {
      _code = code;
      info = null;
    }
    loading = !silent;
    failure = null;
    notifyListeners();
    // Una consulta manual con resultado en pantalla se comporta como un refresco.
    await _fetch(background: silent);
  }

  Future<void> _fetch({required bool background}) async {
    final code = _code;
    if (code == null || (background && _inFlight)) return;
    final requestId = ++_requestId;
    _inFlight = true;
    final previous = info;
    final result = await _getCaseStatus(code);
    // Una consulta posterior (u otro código) ya reemplazó a esta.
    if (requestId != _requestId || _disposed) return;
    _inFlight = false;

    loading = false;
    result.fold(
      (f) {
        if (background && previous != null && f is! NotFoundFailure) {
          // Un corte de red no borra lo que la persona ya está viendo.
          refreshFailure = f;
        } else {
          info = null;
          failure = f;
          refreshFailure = null;
        }
      },
      (value) {
        changeMessage = background && previous != null
            ? _describeChange(previous, value)
            : null;
        info = value;
        failure = null;
        refreshFailure = null;
        lastUpdated = DateTime.now();
      },
    );
    _schedule();
    notifyListeners();
  }

  String? _describeChange(TrackingInfo before, TrackingInfo after) {
    if (before.status != after.status) {
      return 'El estado del caso cambió: ${after.currentStep.label}.';
    }
    if (before.lastNote?.createdAt != after.lastNote?.createdAt &&
        after.lastNote != null) {
      return 'El rescatista dejó una nota nueva.';
    }
    return null;
  }

  /// Programa (o cancela) el refresco según el estado actual.
  void _schedule() {
    final shouldRun =
        !_paused && info != null && !info!.isClosed && failure == null;
    if (!shouldRun) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(
        refreshInterval,
        (_) => _fetch(background: true),
      );
    }
  }

  /// La pantalla dejó de verse (otra pestaña o app en segundo plano).
  void pauseAutoRefresh() {
    if (_paused) return;
    _paused = true;
    _schedule();
    notifyListeners();
  }

  /// La pantalla vuelve a verse: consulta enseguida si la información envejeció.
  void resumeAutoRefresh() {
    if (!_paused) return;
    _paused = false;
    final stale =
        lastUpdated == null ||
        DateTime.now().difference(lastUpdated!) >= refreshInterval;
    if (stale && info != null && !info!.isClosed) {
      unawaited(_fetch(background: true));
    } else {
      _schedule();
      notifyListeners();
    }
  }

  void clearChangeMessage() => changeMessage = null;

  void showValidationError(String message) {
    failure = ValidationFailure(message);
    _schedule();
    notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
