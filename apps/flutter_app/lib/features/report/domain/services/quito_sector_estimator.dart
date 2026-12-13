import '../entities/report_location.dart';

/// RF04: respaldo zonal del DMQ cuando no hay geocodificación disponible
/// (mismo criterio que `NominatimGeocodingAdapter` en el backend).
abstract final class QuitoSectorEstimator {
  static String estimate(GeoPoint p) {
    final lat = p.latitude;
    final lng = p.longitude;
    if (lng > -78.43) return 'Valles de Quito (Cumbayá / Tumbaco)';
    if (lat > -0.10 && lat < 0.05) {
      return 'Norte de Quito (Calderón / Carcelén)';
    }
    if (lat >= -0.20 && lat <= -0.10) {
      return 'Centro Norte (Iñaquito / La Carolina)';
    }
    if (lat >= -0.25 && lat < -0.20) return 'Centro Histórico / San Juan';
    if (lat < -0.25 && lat >= -0.35) {
      return 'Sur de Quito (Quitumbe / Villaflora)';
    }
    return 'Quito, DMQ';
  }
}
