import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/duplicate_candidate.dart';
import '../entities/report_location.dart';
import '../repositories/report_repository.dart';

class FindDuplicatesParams {
  const FindDuplicatesParams({required this.point, this.description});
  final GeoPoint point;
  final String? description;
}

/// RF06: casos activos cercanos y recientes («¿Es este animal?»).
class FindPossibleDuplicates
    implements UseCase<List<DuplicateCandidate>, FindDuplicatesParams> {
  const FindPossibleDuplicates(this._repository);
  final ReportRepository _repository;

  @override
  Future<Result<List<DuplicateCandidate>>> call(FindDuplicatesParams params) {
    final description = params.description?.trim();
    return _repository.findDuplicates(
      params.point,
      description == null || description.isEmpty ? null : description,
    );
  }
}
