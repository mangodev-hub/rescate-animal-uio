import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/report_location.dart';
import '../repositories/location_repository.dart';

/// RF04: «Ubicación detectada» = posición GPS + sector aproximado.
class DetectCurrentLocation implements UseCase<LocationData, NoParams> {
  const DetectCurrentLocation(this._repository);
  final LocationRepository _repository;

  @override
  Future<Result<LocationData>> call(NoParams params) async {
    final position = await _repository.currentPosition();
    return switch (position) {
      Err(:final failure) => Err(failure),
      Ok(value: final point) => Ok(
        LocationData(
          latitude: point.latitude,
          longitude: point.longitude,
          sector: await _repository.sectorFor(point),
          source: LocationSource.detectada,
        ),
      ),
    };
  }
}
