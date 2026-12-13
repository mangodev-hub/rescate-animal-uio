import '../../../../core/result/result.dart';
import '../entities/tracking_info.dart';

/// Contrato de consulta pública del estado de un caso (RF08).
abstract interface class TrackingRepository {
  Future<Result<TrackingInfo>> getByCode(String code);
}
