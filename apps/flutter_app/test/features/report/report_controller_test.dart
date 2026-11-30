import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/domain/report_enums.dart';
import 'package:huellas_uio/core/result/result.dart';
import 'package:huellas_uio/features/report/domain/entities/entities.dart';
import 'package:huellas_uio/features/report/domain/repositories/location_repository.dart';
import 'package:huellas_uio/features/report/domain/usecases/analyze_report_photo.dart';
import 'package:huellas_uio/features/report/domain/usecases/detect_current_location.dart';
import 'package:huellas_uio/features/report/domain/usecases/find_possible_duplicates.dart';
import 'package:huellas_uio/features/report/domain/usecases/resolve_sector.dart';
import 'package:huellas_uio/features/report/domain/usecases/submit_report.dart';
import 'package:huellas_uio/features/report/presentation/controllers/report_controller.dart';

import '../../helpers/fakes.dart';

class _FakeLocationRepository implements LocationRepository {
  @override
  Future<Result<GeoPoint>> currentPosition() async =>
      const Ok(GeoPoint(-0.2, -78.49));

  @override
  Future<String> sectorFor(GeoPoint point) async => 'La Colón, Quito';
}

void main() {
  late FakeReportRepository reports;
  late ReportController controller;

  setUp(() {
    reports = FakeReportRepository();
    final location = _FakeLocationRepository();
    controller = ReportController(
      analyzePhoto: AnalyzeReportPhoto(reports),
      detectCurrentLocation: DetectCurrentLocation(location),
      resolveSector: ResolveSector(location),
      findPossibleDuplicates: FindPossibleDuplicates(reports),
      submitReport: SubmitReport(reports),
    );
  });

  test(
    'flujo completo: foto → GPS → gravedad → código de seguimiento',
    () async {
      final analysis = await controller.processPhoto(jpegBytes);
      expect(analysis?.isAnimalDetected, isTrue);
      expect(controller.step, ReportStep.details);

      await controller.detectLocation();
      expect(controller.location.source, LocationSource.detectada);
      expect(controller.location.sector, 'La Colón, Quito');

      expect(controller.validateDetails(), isFalse);
      expect(controller.severityMissing, isTrue);

      controller
        ..setSeverity(Severity.necesitaAyuda)
        ..toggleCondition(AnimalCondition.sinComida);
      expect(controller.validateDetails(), isTrue);

      expect(await controller.submit(), isTrue);
      expect(controller.step, ReportStep.done);
      expect(controller.created?.trackingCode, 'ABCD234567');
      expect(reports.submitted?.conditions, {AnimalCondition.sinComida});

      controller.reset();
      expect(controller.step, ReportStep.photo);
      expect(controller.location.source, LocationSource.referencial);
    },
  );

  group('Control de peticiones repetidas', () {
    late _SlowReportRepository slow;

    setUp(() {
      slow = _SlowReportRepository();
      final location = _FakeLocationRepository();
      controller = ReportController(
        analyzePhoto: AnalyzeReportPhoto(slow),
        detectCurrentLocation: DetectCurrentLocation(location),
        resolveSector: ResolveSector(location),
        findPossibleDuplicates: FindPossibleDuplicates(slow),
        submitReport: SubmitReport(slow),
      );
    });

    test('si se cambia de foto mientras sube, solo cuenta la última', () async {
      final first = controller.processPhoto(jpegBytes);
      final second = controller.processPhoto(jpegBytes);

      // La segunda subida termina antes que la primera.
      slow.completeUpload(1, '/fotos/segunda.jpg');
      slow.completeUpload(0, '/fotos/primera.jpg');

      expect(await second, isNotNull);
      expect(await first, isNull, reason: 'la respuesta vieja se descarta');
      expect(controller.photo?.photoUrl, '/fotos/segunda.jpg');
      expect(controller.uploading, isFalse);
    });

    test('un doble toque en «Enviar» envía el reporte una sola vez', () async {
      final upload = controller.processPhoto(jpegBytes);
      slow.completeUpload(0, '/fotos/x.jpg');
      await upload;
      controller.setSeverity(Severity.urgente);

      final firstTap = controller.submit();
      final secondTap = controller.submit();
      expect(await secondTap, isFalse);
      slow.completeSubmit();
      expect(await firstTap, isTrue);
      expect(slow.submitCalls, 1);
    });
  });
}

/// Repositorio cuyas respuestas se liberan a mano para simular la red.
class _SlowReportRepository extends FakeReportRepository {
  final _uploads = <Completer<Result<PhotoAnalysis>>>[];
  final _submit = Completer<Result<CreatedReport>>();
  int submitCalls = 0;

  void completeUpload(int index, String url) => _uploads[index].complete(
    Ok(
      PhotoAnalysis(
        photoUrl: url,
        isAnimalDetected: true,
        confidence: 0.9,
        detectedLabel: 'dog',
        bytes: jpegBytes,
      ),
    ),
  );

  void completeSubmit() => _submit.complete(
    const Ok(CreatedReport(trackingCode: 'ABCD234567', message: 'ok')),
  );

  @override
  Future<Result<PhotoAnalysis>> analyzePhoto(
    Uint8List bytes,
    String mimeType,
  ) {
    final pending = Completer<Result<PhotoAnalysis>>();
    _uploads.add(pending);
    return pending.future;
  }

  @override
  Future<Result<CreatedReport>> submit(ReportDraft draft) {
    submitCalls++;
    return _submit.future;
  }
}
