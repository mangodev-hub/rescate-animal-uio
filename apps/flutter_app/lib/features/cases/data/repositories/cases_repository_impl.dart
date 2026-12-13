import '../../../../core/domain/report_enums.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/case_report.dart';
import '../../domain/entities/duplicate_pair.dart';
import '../../domain/repositories/cases_repository.dart';
import '../datasources/cases_remote_data_source.dart';

class CasesRepositoryImpl implements CasesRepository {
  const CasesRepositoryImpl(this._remote);
  final CasesRemoteDataSource _remote;

  @override
  Future<Result<List<CaseReport>>> getMyReports() => guard(_remote.myReports);

  @override
  Future<Result<List<CaseReport>>> getRescuerReports(
    RescuerFilter filter, {
    double? lat,
    double? lng,
  }) => guard(() => _remote.rescuerReports(filter, lat: lat, lng: lng));

  @override
  Future<Result<String>> assignCase(String id) =>
      guard(() => _remote.assignCase(id));

  @override
  Future<Result<String>> addCaseNote(String id, String note) =>
      guard(() => _remote.addNote(id, note));

  @override
  Future<Result<String>> discardReport(String id, String reason) =>
      guard(() => _remote.discard(id, reason));

  @override
  Future<Result<String>> updateCaseStatus(
    String id,
    CaseStep status,
    String? note,
  ) => guard(() => _remote.updateStatus(id, status, note));

  @override
  Future<Result<List<DuplicatePair>>> getDuplicatePairs() =>
      guard(_remote.duplicatePairs);

  @override
  Future<Result<String>> mergeDuplicateReports({
    required String duplicateId,
    required String targetId,
  }) => guard(
    () => _remote.mergeDuplicate(
      duplicateId: duplicateId,
      targetId: targetId,
    ),
  );

  @override
  Future<Result<String>> dismissDuplicatePair(
    String reportAId,
    String reportBId,
  ) => guard(() => _remote.dismissDuplicate(reportAId, reportBId));
}
