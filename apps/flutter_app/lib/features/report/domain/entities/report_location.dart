/// Coordenada WGS84 sin dependencias de paquetes de mapas.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

/// Origen de la ubicación mostrada al ciudadano (RF04).
enum LocationSource {
  /// GPS no disponible: punto por defecto en La Carolina, Quito.
  referencial,

  /// «Ubicación detectada» por GPS.
  detectada,

  /// «Ubicación confirmada en mapa».
  confirmada,
}

/// RF04 (HU04): ubicación del incidente.
class LocationData {
  const LocationData({
    required this.latitude,
    required this.longitude,
    required this.sector,
    required this.source,
  });

  /// Ubicación referencial del DMQ cuando no hay GPS.
  static const quitoDefault = LocationData(
    latitude: -0.180653,
    longitude: -78.467834,
    sector: 'La Carolina / Iñaquito, Quito',
    source: LocationSource.referencial,
  );

  final double latitude;
  final double longitude;
  final String sector;
  final LocationSource source;

  GeoPoint get point => GeoPoint(latitude, longitude);
}
