import '../../../../core/network/api_client.dart';
import '../../domain/entities/tracking_info.dart';
import '../models/tracking_info_model.dart';

class TrackingRemoteDataSource {
  const TrackingRemoteDataSource(this._api);
  final ApiClient _api;

  /// Endpoint público (sin sesión ni caché) para reflejar cambios de inmediato.
  Future<TrackingInfo> fetch(String code) async {
    final data = await _api.get(
      '/api/v1/reports/track/${Uri.encodeComponent(code)}',
      auth: false,
    );
    return TrackingInfoModel.fromJson(data);
  }
}
