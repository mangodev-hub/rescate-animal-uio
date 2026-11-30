import type { Severity } from "./report";

// Re-exportados por compatibilidad con los módulos que ya los importan desde aquí.
export { CONDITIONS, SEVERITIES, type Condition } from "./report";

export const SEVERITY_WEIGHT: Record<Severity, number> = {
  URGENTE: 3,
  NECESITA_AYUDA: 2,
  ESTABLE: 1,
};

/** RF05: puntaje simple de prioridad para ordenar la bandeja del rescatista. */
export function priorityScore(severity: Severity | null, conditions: string[]): number {
  const base = severity ? SEVERITY_WEIGHT[severity] * 10 : 5;
  const critical = conditions.filter((c) => c === "ATROPELLADO" || c === "HERIDO").length;
  return base + critical * 2 + conditions.length;
}

// RF08 (HU08): línea de estados pública.
export const TIMELINE_STEPS = ["REPORTADO", "EN_RUTA", "RESCATADO", "CERRADO"] as const;
export type TimelineStep = (typeof TIMELINE_STEPS)[number];

/** Estados que un rescatista verificado puede asignar desde el panel. */
export const RESCUER_ASSIGNABLE_STATUSES = ["EN_RUTA", "RESCATADO", "CERRADO"] as const;
export type RescuerAssignableStatus = (typeof RESCUER_ASSIGNABLE_STATUSES)[number];

/** Casos que aún esperan atención (alertas operativas). */
export const ACTIVE_STATUSES = ["REPORTADO", "EN_RUTA"];

export const isActiveStatus = (status: string) => ACTIVE_STATUSES.includes(status);

/** Estados terminales: el caso ya no admite cambios. */
export const FINAL_STATUSES = ["CERRADO", "CANCELADO", "DESCARTADO"];

const STEP_LABEL: Record<TimelineStep, string> = {
  REPORTADO: "Reportado",
  EN_RUTA: "En ruta",
  RESCATADO: "Rescatado",
  CERRADO: "Cerrado",
};

/**
 * RF08: el caso solo avanza (Reportado → En ruta → Rescatado → Cerrado) y se puede
 * saltar pasos, pero nunca retroceder ni reabrir un caso cerrado o descartado.
 * Devuelve el motivo del rechazo, o `null` si la transición es válida.
 */
export function statusTransitionError(
  current: string,
  next: RescuerAssignableStatus,
): string | null {
  if (FINAL_STATUSES.includes(current)) {
    return "El caso ya está cerrado y no admite más cambios.";
  }
  const from = timelineStepFor(current);
  if (TIMELINE_STEPS.indexOf(next) <= TIMELINE_STEPS.indexOf(from)) {
    return `El caso ya está en «${STEP_LABEL[from]}». Solo puede avanzar hacia un estado posterior.`;
  }
  return null;
}

/** Traduce el estado operativo (incluye los heredados) a un paso de la línea de tiempo. */
export function timelineStepFor(status: string): TimelineStep {
  switch (status) {
    case "EN_RUTA":
      return "EN_RUTA";
    case "RESCATADO":
    case "RESUELTO":
      return "RESCATADO";
    case "CERRADO":
    case "CANCELADO":
    case "DESCARTADO":
      return "CERRADO";
    default:
      return "REPORTADO";
  }
}
