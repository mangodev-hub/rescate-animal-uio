import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/case_report.dart';
import '../repositories/cases_repository.dart';

class GetRescuerReportsParams {
  const GetRescuerReportsParams({
    required this.filter,
    this.lat,
    this.lng,
  });

  final RescuerFilter filter;
  final double? lat;
  final double? lng;
}

class GetRescuerReports
    implements UseCase<List<CaseReport>, GetRescuerReportsParams> {
  const GetRescuerReports(this._repository);
  final CasesRepository _repository;

  @override
  Future<Result<List<CaseReport>>> call(GetRescuerReportsParams params) =>
      _repository.getRescuerReports(
        params.filter,
        lat: params.lat,
        lng: params.lng,
      );
}
