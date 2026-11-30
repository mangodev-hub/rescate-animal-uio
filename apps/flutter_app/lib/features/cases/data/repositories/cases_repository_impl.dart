import '../../../../core/domain/report_enums.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/case_report.dart';
import '../../domain/repositories/cases_repository.dart';
import '../datasources/cases_remote_data_source.dart';

class CasesRepositoryImpl implements CasesRepository {
  const CasesRepositoryImpl(this._remote);
  final CasesRemoteDataSource _remote;

  @override
  Future<Result<List<CaseReport>>> getMyReports() => guard(_remote.myReports);

  @override
  Future<Result<List<CaseReport>>> getRescuerReports(RescuerFilter filter) =>
      guard(() => _remote.rescuerReports(filter));

  @override
  Future<Result<String>> discardReport(String id, String reason) =>
      guard(() => _remote.discard(id, reason));

  @override
  Future<Result<String>> updateCaseStatus(
    String id,
    CaseStep status,
    String? note,
  ) => guard(() => _remote.updateStatus(id, status, note));
}
