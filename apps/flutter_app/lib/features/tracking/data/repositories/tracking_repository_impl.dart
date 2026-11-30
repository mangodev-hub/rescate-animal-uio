import '../../../../core/result/result.dart';
import '../../domain/entities/tracking_info.dart';
import '../../domain/repositories/tracking_repository.dart';
import '../datasources/tracking_remote_data_source.dart';

class TrackingRepositoryImpl implements TrackingRepository {
  const TrackingRepositoryImpl(this._remote);
  final TrackingRemoteDataSource _remote;

  @override
  Future<Result<TrackingInfo>> getByCode(String code) =>
      guard(() => _remote.fetch(code));
}
