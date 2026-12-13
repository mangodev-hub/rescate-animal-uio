import '../../domain/entities/system_config.dart';

abstract final class SystemConfigModel {
  static SystemConfig fromJson(Map<String, dynamic> json) {
    final raw = (json['config'] as Map<String, dynamic>?) ?? json;
    return SystemConfig(
      duplicateRadiusMeters:
          (raw['duplicateRadiusMeters'] as num?)?.toInt() ?? 300,
      duplicateWindowMinutes:
          (raw['duplicateWindowMinutes'] as num?)?.toInt() ?? 2880,
      duplicateMinTextSimilarity:
          (raw['duplicateMinTextSimilarity'] as num?)?.toDouble() ?? 0.1,
      weightSeverity: (raw['weightSeverity'] as num?)?.toDouble() ?? 0.55,
      weightAge: (raw['weightAge'] as num?)?.toDouble() ?? 0.25,
      weightDistance: (raw['weightDistance'] as num?)?.toDouble() ?? 0.2,
    );
  }
}
