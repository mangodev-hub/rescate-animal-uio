import '../../../../core/result/result.dart';
import '../../domain/entities/report_location.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/services/quito_sector_estimator.dart';
import '../datasources/location_data_sources.dart';

class LocationRepositoryImpl implements LocationRepository {
  const LocationRepositoryImpl(this._device, this._geocoding);

  final DeviceLocationDataSource _device;
  final GeocodingRemoteDataSource _geocoding;

  @override
  Future<Result<GeoPoint>> currentPosition() => guard(_device.currentPosition);

  @override
  Future<String> sectorFor(GeoPoint point) async {
    try {
      return await _geocoding.reverseGeocode(point) ??
          QuitoSectorEstimator.estimate(point);
    } catch (_) {
      return QuitoSectorEstimator.estimate(point);
    }
  }
}
