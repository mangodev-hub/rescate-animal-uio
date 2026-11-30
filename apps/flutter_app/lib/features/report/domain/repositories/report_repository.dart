import 'dart:typed_data';

import '../../../../core/result/result.dart';
import '../entities/entities.dart';

/// Contrato del flujo de reporte público (RF02, RF03, RF06, RF07).
abstract interface class ReportRepository {
  /// Sube la foto y obtiene el veredicto de la IA del servidor.
  Future<Result<PhotoAnalysis>> analyzePhoto(Uint8List bytes, String mimeType);

  Future<Result<List<DuplicateCandidate>>> findDuplicates(
    GeoPoint point,
    String? description,
  );

  Future<Result<CreatedReport>> submit(ReportDraft draft);
}
