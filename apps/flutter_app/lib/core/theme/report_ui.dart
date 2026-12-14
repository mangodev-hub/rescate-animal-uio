import 'package:flutter/material.dart';

import '../domain/report_enums.dart';
import 'app_colors.dart';

export '../domain/report_enums.dart';

/// Presentación de los valores del dominio: textos, íconos y colores.
/// El dominio queda en Dart puro; la UI se resuelve aquí.
extension SeverityUi on Severity {
  String get label => switch (this) {
    Severity.estable => 'Estable',
    Severity.necesitaAyuda => 'Necesita ayuda',
    Severity.urgente => 'Urgente',
  };

  String get hint => switch (this) {
    Severity.estable => 'Camina bien',
    Severity.necesitaAyuda => 'Flaco o cojea',
    Severity.urgente => 'Herido o en peligro',
  };

  IconData get icon => switch (this) {
    Severity.estable => Icons.pets_rounded,
    Severity.necesitaAyuda => Icons.healing_rounded,
    Severity.urgente => Icons.emergency_rounded,
  };

  Color get color => switch (this) {
    Severity.estable => AppColors.leaf,
    Severity.necesitaAyuda => AppColors.terracottaDeep,
    Severity.urgente => AppColors.brick,
  };

  /// Franja de triaje en las tarjetas de caso.
  Color get stripe => switch (this) {
    Severity.estable => AppColors.leaf,
    Severity.necesitaAyuda => AppColors.terracotta,
    Severity.urgente => AppColors.brick,
  };

  Color get background => switch (this) {
    Severity.estable => AppColors.leafSoft,
    Severity.necesitaAyuda => AppColors.warm,
    Severity.urgente => AppColors.brickSoft,
  };
}

extension AnimalConditionUi on AnimalCondition {
  String get label => switch (this) {
    AnimalCondition.herido => 'Herido',
    AnimalCondition.atropellado => 'Atropellado',
    AnimalCondition.sinComida => 'Sin comida',
    AnimalCondition.atrapado => 'Atrapado',
  };

  IconData get icon => switch (this) {
    AnimalCondition.herido => Icons.personal_injury_rounded,
    AnimalCondition.atropellado => Icons.car_crash_rounded,
    AnimalCondition.sinComida => Icons.no_food_rounded,
    AnimalCondition.atrapado => Icons.fence_rounded,
  };
}

extension CaseStepUi on CaseStep {
  String get label => switch (this) {
    CaseStep.reportado => 'Reportado',
    CaseStep.enRuta => 'En ruta',
    CaseStep.rescatado => 'Rescatado',
    CaseStep.cerrado => 'Cerrado',
  };

  String get description => switch (this) {
    CaseStep.reportado =>
      'Recibimos el reporte y alertamos a rescatistas cercanos.',
    CaseStep.enRuta => 'Un rescatista va en camino.',
    CaseStep.rescatado => 'El animal ya está a salvo.',
    CaseStep.cerrado => 'El caso fue cerrado.',
  };

  IconData get icon => switch (this) {
    CaseStep.reportado => Icons.campaign_rounded,
    CaseStep.enRuta => Icons.directions_run_rounded,
    CaseStep.rescatado => Icons.volunteer_activism_rounded,
    CaseStep.cerrado => Icons.task_alt_rounded,
  };
}

/// Lo que vio el modelo de visión (RF03), en palabras del usuario.
String detectionLabel(String? raw) => switch (raw) {
  'dog' => 'perro',
  'cat' => 'gato',
  'other_animal' => 'otro animal',
  'persona_detectada' => 'una persona',
  'objeto_o_paisaje' => 'un objeto o paisaje',
  'no_animal' => 'ningún animal',
  'no_se_pudo_analizar' || null => 'sin análisis',
  _ => raw.replaceAll('_', ' '),
};

class StatusStyle {
  const StatusStyle(this.label, this.color, this.background);
  final String label;
  final Color color;
  final Color background;
}

StatusStyle caseStatusStyle(String status) => switch (status) {
  'REPORTADO' => const StatusStyle(
    'Reportado',
    AppColors.forestDeep,
    AppColors.forestSoft,
  ),
  'EN_RUTA' => const StatusStyle(
    'En ruta',
    AppColors.terracottaDeep,
    AppColors.warm,
  ),
  'RESCATADO' || 'RESUELTO' => const StatusStyle(
    'Rescatado',
    AppColors.leaf,
    AppColors.leafSoft,
  ),
  'CERRADO' => const StatusStyle(
    'Cerrado',
    AppColors.muted,
    AppColors.sandDeep,
  ),
  'CANCELADO' => const StatusStyle(
    'Cancelado',
    AppColors.muted,
    AppColors.sandDeep,
  ),
  'DESCARTADO' => const StatusStyle(
    'Descartado',
    AppColors.brick,
    AppColors.brickSoft,
  ),
  _ => StatusStyle(status, AppColors.muted, AppColors.sandDeep),
};

StatusStyle verificationStyle(String status) => switch (status) {
  'VERIFICADO' => const StatusStyle(
    'Foto verificada',
    AppColors.leaf,
    AppColors.leafSoft,
  ),
  'POR_VERIFICAR' => const StatusStyle(
    'Por verificar',
    AppColors.terracottaDeep,
    AppColors.warm,
  ),
  'DESCARTADO' => const StatusStyle(
    'Descartado',
    AppColors.brick,
    AppColors.brickSoft,
  ),
  _ => StatusStyle(status, AppColors.muted, AppColors.sandDeep),
};
