import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/report_location.dart';
import '../repositories/location_repository.dart';

/// RF04: sector aproximado en tiempo real al mover el pin del mapa.
class ResolveSector implements UseCase<String, GeoPoint> {
  const ResolveSector(this._repository);
  final LocationRepository _repository;

  @override
  Future<Result<String>> call(GeoPoint point) async =>
      Ok(await _repository.sectorFor(point));
}
