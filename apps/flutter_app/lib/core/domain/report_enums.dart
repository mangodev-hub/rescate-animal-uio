/// Núcleo compartido del dominio (Dart puro): valores de negocio del reporte
/// usados por los módulos de reporte, seguimiento y casos.
library;

/// RF05 (HU05): nivel de gravedad «¿Cómo se ve?».
enum Severity {
  estable('ESTABLE'),
  necesitaAyuda('NECESITA_AYUDA'),
  urgente('URGENTE');

  const Severity(this.api);
  final String api;

  static Severity? fromApi(String? value) {
    for (final s in values) {
      if (s.api == value) return s;
    }
    return null;
  }
}

/// RF05 (HU05): condiciones opcionales «¿Qué le pasa?».
enum AnimalCondition {
  herido('HERIDO'),
  atropellado('ATROPELLADO'),
  sinComida('SIN_COMIDA'),
  atrapado('ATRAPADO');

  const AnimalCondition(this.api);
  final String api;

  static AnimalCondition? fromApi(String value) {
    for (final c in values) {
      if (c.api == value) return c;
    }
    return null;
  }
}

/// RF08 (HU08): ciclo de vida público del caso.
enum CaseStep {
  reportado('REPORTADO'),
  enRuta('EN_RUTA'),
  rescatado('RESCATADO'),
  cerrado('CERRADO');

  const CaseStep(this.api);
  final String api;

  static CaseStep fromApi(String? value) {
    for (final s in values) {
      if (s.api == value) return s;
    }
    return CaseStep.reportado;
  }
}

/// Un caso sigue activo mientras no fue rescatado, cerrado, cancelado o descartado.
bool isActiveStatus(String status) =>
    status == 'REPORTADO' || status == 'EN_RUTA';

/// Estados terminales: el caso ya no admite cambios.
const finalStatuses = {'CERRADO', 'CANCELADO', 'DESCARTADO'};

/// RF08: pasos a los que puede avanzar un caso (nunca retrocede ni se reabre).
/// Misma regla que `statusTransitionError` del backend.
List<CaseStep> nextCaseSteps(String status) {
  if (finalStatuses.contains(status)) return const [];
  final current = status == 'RESUELTO'
      ? CaseStep.rescatado
      : CaseStep.fromApi(status);
  return CaseStep.values.where((s) => s.index > current.index).toList();
}
