import 'dart:typed_data';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/photo_analysis.dart';
import '../repositories/report_repository.dart';
import '../services/photo_validator.dart';

/// RF02 + RF03: valida formato y tamaño, sube la foto y obtiene el análisis de IA.
class AnalyzeReportPhoto implements UseCase<PhotoAnalysis, Uint8List> {
  const AnalyzeReportPhoto(this._repository);
  final ReportRepository _repository;

  @override
  Future<Result<PhotoAnalysis>> call(Uint8List bytes) async {
    final error = PhotoValidator.validate(bytes);
    if (error != null) return Err(ValidationFailure(error));
    return _repository.analyzePhoto(bytes, PhotoValidator.detectMime(bytes)!);
  }
}
