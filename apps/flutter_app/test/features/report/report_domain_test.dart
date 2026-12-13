import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/domain/report_enums.dart';
import 'package:huellas_uio/core/error/failures.dart';
import 'package:huellas_uio/core/result/result.dart';
import 'package:huellas_uio/features/report/data/models/report_models.dart';
import 'package:huellas_uio/features/report/domain/entities/entities.dart';
import 'package:huellas_uio/features/report/domain/services/photo_validator.dart';
import 'package:huellas_uio/features/report/domain/services/quito_sector_estimator.dart';
import 'package:huellas_uio/features/report/domain/usecases/analyze_report_photo.dart';
import 'package:huellas_uio/features/report/domain/usecases/find_possible_duplicates.dart';
import 'package:huellas_uio/features/report/domain/usecases/submit_report.dart';

import '../../helpers/fakes.dart';

void main() {
  group('RF02 · PhotoValidator', () {
    test('acepta JPEG y PNG por sus bytes reales', () {
      expect(PhotoValidator.detectMime(jpegBytes), 'image/jpeg');
      expect(
        PhotoValidator.detectMime(
          Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        ),
        'image/png',
      );
    });

    test('rechaza GIF, MP4, archivos vacíos y mayores a 8 MB', () {
      expect(
        PhotoValidator.validate(Uint8List.fromList('GIF89a..'.codeUnits)),
        isNotNull,
      );
      expect(
        PhotoValidator.validate(
          Uint8List.fromList([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70]),
        ),
        isNotNull,
      );
      expect(PhotoValidator.validate(Uint8List(0)), isNotNull);
      final big = Uint8List(PhotoValidator.maxBytes + 1)
        ..[0] = 0xFF
        ..[1] = 0xD8
        ..[2] = 0xFF;
      expect(PhotoValidator.validate(big), contains('8 MB'));
    });
  });

  group('RF02/RF03 · AnalyzeReportPhoto', () {
    test('no llama al servidor si el formato es inválido', () async {
      final repo = FakeReportRepository();
      final result = await AnalyzeReportPhoto(repo)(
        Uint8List.fromList('GIF89a..'.codeUnits),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repo.analyzeCalls, 0);
    });

    test('sube la foto válida', () async {
      final repo = FakeReportRepository();
      final result = await AnalyzeReportPhoto(repo)(jpegBytes);
      expect(result.isOk, isTrue);
      expect(repo.analyzeCalls, 1);
    });
  });

  group('RF04 · QuitoSectorEstimator', () {
    test('estima zonas del DMQ sin conexión', () {
      expect(
        QuitoSectorEstimator.estimate(const GeoPoint(-0.18, -78.48)),
        contains('La Carolina'),
      );
      expect(
        QuitoSectorEstimator.estimate(const GeoPoint(-0.30, -78.55)),
        contains('Sur de Quito'),
      );
      expect(
        QuitoSectorEstimator.estimate(const GeoPoint(-0.20, -78.40)),
        contains('Cumbayá'),
      );
    });
  });

  group('RF05/RF07 · SubmitReport', () {
    ReportDraft draft({Severity? severity}) => ReportDraft(
      photo: samplePhoto(),
      continuedAnyway: false,
      location: LocationData.quitoDefault,
      severity: severity,
      conditions: const {AnimalCondition.herido},
    );

    test('exige la gravedad antes de enviar', () async {
      final repo = FakeReportRepository();
      final result = await SubmitReport(repo)(draft());
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repo.submitted, isNull);
    });

    test('envía el reporte y devuelve el código de seguimiento', () async {
      final repo = FakeReportRepository();
      final result = await SubmitReport(repo)(
        draft(severity: Severity.urgente),
      );
      expect(result.valueOrNull?.trackingCode, 'ABCD234567');
      expect(repo.submitted?.severity, Severity.urgente);
    });
  });

  group('RF06 · FindPossibleDuplicates', () {
    test('no envía descripciones vacías', () async {
      final repo = FakeReportRepository();
      await FindPossibleDuplicates(repo)(
        const FindDuplicatesParams(
          point: GeoPoint(-0.2, -78.49),
          description: '   ',
        ),
      );
      expect(repo.lastDescription, isNull);
    });

    test('duplicateFromJson parsea candidato sin trackingCode', () {
      final candidate = ReportModels.duplicateFromJson({
        'id': 'rep-1',
        'description': 'Perro café cerca del parque',
        'photoUrl': 'https://storage.test/reportes/1.jpg',
        'sector': 'Iñaquito, Quito',
        'severity': 'URGENTE',
        'status': 'REPORTADO',
        'createdAt': '2026-12-01T10:00:00.000Z',
        'distanceMeters': 85,
        'textSimilarity': 0.72,
        'linkedReportsCount': 2,
      });

      expect(candidate.id, 'rep-1');
      expect(candidate.description, 'Perro café cerca del parque');
      expect(candidate.distanceMeters, 85);
      expect(candidate.textSimilarity, 0.72);
      expect(candidate.linkedReportsCount, 2);
    });
  });

  test('los valores de dominio coinciden con el contrato del backend', () {
    expect(Severity.values.map((s) => s.api), [
      'ESTABLE',
      'NECESITA_AYUDA',
      'URGENTE',
    ]);
    expect(AnimalCondition.values.map((c) => c.api), [
      'HERIDO',
      'ATROPELLADO',
      'SIN_COMIDA',
      'ATRAPADO',
    ]);
    expect(const Ok(1).isOk, isTrue);
  });
}
