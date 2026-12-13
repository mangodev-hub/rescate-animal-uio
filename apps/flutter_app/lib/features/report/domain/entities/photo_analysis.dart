import 'dart:typed_data';

/// RF02 / RF03: foto subida y veredicto de la IA (calculado en el servidor).
class PhotoAnalysis {
  const PhotoAnalysis({
    required this.photoUrl,
    required this.isAnimalDetected,
    required this.confidence,
    required this.detectedLabel,
    required this.bytes,
    this.warning,
  });

  final String photoUrl;
  final bool isAnimalDetected;
  final double confidence;
  final String detectedLabel;
  final String? warning;

  /// Copia local para previsualizar sin volver a descargarla.
  final Uint8List bytes;
}
