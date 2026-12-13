/// RF07 (HU07): reporte registrado con su código de seguimiento.
class CreatedReport {
  const CreatedReport({
    required this.trackingCode,
    required this.message,
    this.linkedToTrackingCode,
  });

  final String trackingCode;
  final String message;

  /// Código del caso principal si el usuario eligió «Sí, es el mismo» (RF06).
  final String? linkedToTrackingCode;
}
