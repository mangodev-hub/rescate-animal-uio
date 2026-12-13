import '../../../../core/domain/report_enums.dart';
import '../../../../core/result/result.dart';
import '../entities/case_report.dart';
import '../entities/duplicate_pair.dart';

/// Contrato de gestión de casos (HU09–HU11, requiere sesión).
abstract interface class CasesRepository {
  /// Reportes creados por el usuario autenticado.
  Future<Result<List<CaseReport>>> getMyReports();

  /// Bandeja del rescatista verificado (403 si la cuenta está pendiente).
  Future<Result<List<CaseReport>>> getRescuerReports(
    RescuerFilter filter, {
    double? lat,
    double? lng,
  });

  /// HU11: asignarse un caso abierto.
  Future<Result<String>> assignCase(String id);

  /// HU11: guardar nota inmutable en la bitácora manteniendo el estado vigente.
  Future<Result<String>> addCaseNote(String id, String note);

  Future<Result<String>> discardReport(String id, String reason);

  Future<Result<String>> updateCaseStatus(
    String id,
    CaseStep status,
    String? note,
  );

  /// HU10: pares sugeridos como posibles duplicados.
  Future<Result<List<DuplicatePair>>> getDuplicatePairs();

  /// HU10: consolidar dos reportes en un solo caso.
  Future<Result<String>> mergeDuplicateReports({
    required String duplicateId,
    required String targetId,
  });

  /// HU10: marcar el par como «Son distintos».
  Future<Result<String>> dismissDuplicatePair(
    String reportAId,
    String reportBId,
  );
}
