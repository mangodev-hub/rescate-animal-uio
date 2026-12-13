/// Parámetros operativos de duplicados y priorización multicriterio (HU12).
class SystemConfig {
  const SystemConfig({
    required this.duplicateRadiusMeters,
    required this.duplicateWindowMinutes,
    required this.duplicateMinTextSimilarity,
    required this.weightSeverity,
    required this.weightAge,
    required this.weightDistance,
  });

  final int duplicateRadiusMeters;
  final int duplicateWindowMinutes;
  final double duplicateMinTextSimilarity;
  final double weightSeverity;
  final double weightAge;
  final double weightDistance;
}
