import '../../../../core/result/result.dart';
import '../entities/report_location.dart';

/// Contrato de ubicación (RF04): GPS del dispositivo + sector aproximado.
abstract interface class LocationRepository {
  Future<Result<GeoPoint>> currentPosition();

  /// Barrio/parroquia de Quito. Nunca falla: usa un respaldo zonal sin conexión.
  Future<String> sectorFor(GeoPoint point);
}
