import '../../../../core/domain/report_enums.dart';
import '../../../../core/result/result.dart';
import '../entities/case_report.dart';

/// Contrato de gestión de casos (requiere sesión).
abstract interface class CasesRepository {
  /// Reportes creados por el usuario autenticado.
  Future<Result<List<CaseReport>>> getMyReports();

  /// Bandeja del rescatista verificado (403 si la cuenta está pendiente).
  Future<Result<List<CaseReport>>> getRescuerReports(RescuerFilter filter);

  Future<Result<String>> discardReport(String id, String reason);

  Future<Result<String>> updateCaseStatus(
    String id,
    CaseStep status,
    String? note,
  );
}
