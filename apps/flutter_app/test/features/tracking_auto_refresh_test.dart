import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/domain/report_enums.dart';
import 'package:huellas_uio/core/error/failures.dart';
import 'package:huellas_uio/core/result/result.dart';
import 'package:huellas_uio/features/tracking/domain/entities/tracking_info.dart';
import 'package:huellas_uio/features/tracking/domain/repositories/tracking_repository.dart';
import 'package:huellas_uio/features/tracking/domain/usecases/get_case_status.dart';
import 'package:huellas_uio/features/tracking/presentation/controllers/tracking_controller.dart';

/// Devuelve las respuestas en orden y repite la última.
class ScriptedTrackingRepository implements TrackingRepository {
  ScriptedTrackingRepository(this.responses);
  final List<Result<TrackingInfo>> responses;
  int calls = 0;

  @override
  Future<Result<TrackingInfo>> getByCode(String code) async {
    final index = calls < responses.length ? calls : responses.length - 1;
    calls++;
    return responses[index];
  }
}

TrackingInfo caseWith(String status, {String? note}) => TrackingInfo(
  trackingCode: 'M38GBQV7W4',
  title: 'Perro herido',
  photoUrl: '/uploads/x.jpg',
  createdAt: DateTime(2026, 11, 9),
  status: status,
  currentStep: CaseStep.fromApi(status),
  timeline: const [],
  conditions: const [],
  verificationStatus: 'VERIFICADO',
  linkedReportsCount: 0,
  lastNote: note == null
      ? null
      : RescuerNote(
          status: status,
          note: note,
          createdAt: DateTime(2026, 11, 9, 12),
        ),
);

const tick = Duration(milliseconds: 30);
Future<void> waitTicks(int n) => Future.delayed(tick * n + tick ~/ 2);

TrackingController controllerFor(ScriptedTrackingRepository repo) =>
    TrackingController(GetCaseStatus(repo), refreshInterval: tick);

void main() {
  group('RF08 · refresco automático de la consulta por código', () {
    test('refleja el cambio de estado sin que la persona recargue', () async {
      final repo = ScriptedTrackingRepository([
        Ok(caseWith('REPORTADO')),
        Ok(caseWith('EN_RUTA', note: 'Voy en camino')),
      ]);
      final controller = controllerFor(repo);
      await controller.load('M38GBQV7W4');
      expect(controller.autoRefreshActive, isTrue);

      await waitTicks(1);
      expect(controller.info?.status, 'EN_RUTA');
      expect(controller.changeMessage, contains('En ruta'));
      controller.dispose();
    });

    test('se detiene cuando el caso se cierra', () async {
      final repo = ScriptedTrackingRepository([
        Ok(caseWith('RESCATADO')),
        Ok(caseWith('CERRADO')),
      ]);
      final controller = controllerFor(repo);
      await controller.load('M38GBQV7W4');
      await waitTicks(1);
      expect(controller.info?.isClosed, isTrue);
      expect(controller.autoRefreshActive, isFalse);

      final callsWhenClosed = repo.calls;
      await waitTicks(3);
      expect(
        repo.calls,
        callsWhenClosed,
        reason: 'no consulta un caso cerrado',
      );
      controller.dispose();
    });

    test('un corte de red conserva lo mostrado y sigue reintentando', () async {
      final repo = ScriptedTrackingRepository([
        Ok(caseWith('EN_RUTA')),
        const Err(NetworkFailure('Sin conexión')),
      ]);
      final controller = controllerFor(repo);
      await controller.load('M38GBQV7W4');
      await waitTicks(1);
      expect(controller.info?.status, 'EN_RUTA');
      expect(controller.failure, isNull);
      expect(controller.refreshFailure, isA<NetworkFailure>());
      expect(controller.autoRefreshActive, isTrue);
      controller.dispose();
    });

    test('en pausa no consulta; al volver consulta enseguida', () async {
      final repo = ScriptedTrackingRepository([
        Ok(caseWith('REPORTADO')),
        Ok(caseWith('EN_RUTA')),
      ]);
      final controller = controllerFor(repo);
      await controller.load('M38GBQV7W4');
      controller.pauseAutoRefresh();
      expect(controller.autoRefreshActive, isFalse);

      await waitTicks(3);
      expect(repo.calls, 1);

      controller.resumeAutoRefresh();
      await waitTicks(0);
      expect(repo.calls, 2);
      expect(controller.info?.status, 'EN_RUTA');
      controller.dispose();
    });
  });
}
