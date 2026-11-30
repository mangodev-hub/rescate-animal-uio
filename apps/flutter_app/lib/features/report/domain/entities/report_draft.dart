import '../../../../core/domain/report_enums.dart';
import 'photo_analysis.dart';
import 'report_location.dart';

/// Datos que el ciudadano completa antes de enviar el reporte.
class ReportDraft {
  const ReportDraft({
    required this.photo,
    required this.continuedAnyway,
    required this.location,
    required this.severity,
    required this.conditions,
    this.description,
    this.parentReportId,
  });

  final PhotoAnalysis photo;

  /// RF03: el usuario eligió «Continuar de todos modos» → POR_VERIFICAR.
  final bool continuedAnyway;
  final LocationData location;

  /// RF05: obligatoria.
  final Severity? severity;
  final Set<AnimalCondition> conditions;
  final String? description;

  /// RF06: caso existente al que se asocia el reporte.
  final String? parentReportId;
}
