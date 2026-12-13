import type { Severity } from "./report";
import { haversineMeters } from "./similarity";

// Re-exportados por compatibilidad con los módulos que ya los importan desde aquí.
export { CONDITIONS, SEVERITIES, type Condition } from "./report";

export const SEVERITY_WEIGHT: Record<Severity, number> = {
  URGENTE: 3,
  NECESITA_AYUDA: 2,
  ESTABLE: 1,
};

/** RF05: puntaje simple de prioridad (compatibilidad con reglas base). */
export function priorityScore(severity: Severity | null, conditions: string[]): number {
  const base = severity ? SEVERITY_WEIGHT[severity] * 10 : 5;
  const critical = conditions.filter((c) => c === "ATROPELLADO" || c === "HERIDO").length;
  return base + critical * 2 + conditions.length;
}

export interface PriorityWeights {
  severity: number;
  age: number;
  distance: number;
}

export interface MulticriteriaPriorityResult {
  /** Puntaje ponderado en escala 0–100 (mayor = más prioritario). */
  score: number;
  /** Distancia en metros al rescatista si compartió coordenadas, o `null`. */
  distanceMeters: number | null;
  /** Criterios normalizados individualmente en [0, 1]. */
  breakdown: {
    severity: number;
    age: number;
    distance: number;
  };
}

const AGE_HORIZON_HOURS = 24;
const OPERATIONAL_RADIUS_METERS = 15_000;

/**
 * HU09 (WSM — Weighted Sum Model):
 * `Puntaje = w1·Gravedad + w2·Antigüedad + w3·Distancia al rescatista` (escalado 0–100).
 */
export function computeMulticriteriaPriority(input: {
  severity: Severity | null;
  conditions: string[];
  createdAt: Date;
  latitude: number | null;
  longitude: number | null;
  rescuerLat?: number | null;
  rescuerLng?: number | null;
  weights?: PriorityWeights;
  now?: number;
}): MulticriteriaPriorityResult {
  const w = input.weights ?? { severity: 0.55, age: 0.25, distance: 0.2 };
  const now = input.now ?? Date.now();

  const severityBase = switchSeverityBase(input.severity);
  const criticalCount = input.conditions.filter(
    (c) => c === "ATROPELLADO" || c === "HERIDO",
  ).length;
  const otherCount = input.conditions.length - criticalCount;
  const severityNorm = Math.min(1, severityBase + criticalCount * 0.05 + otherCount * 0.025);

  const ageHours = Math.max(0, (now - input.createdAt.getTime()) / 3_600_000);
  const ageNorm = Math.min(1, ageHours / AGE_HORIZON_HOURS);

  let distanceMeters: number | null = null;
  let distanceNorm = 0.5;
  if (
    input.latitude !== null &&
    input.longitude !== null &&
    input.rescuerLat !== undefined &&
    input.rescuerLat !== null &&
    input.rescuerLng !== undefined &&
    input.rescuerLng !== null
  ) {
    distanceMeters = Math.round(
      haversineMeters(input.rescuerLat, input.rescuerLng, input.latitude, input.longitude),
    );
    distanceNorm = Math.max(0, 1 - distanceMeters / OPERATIONAL_RADIUS_METERS);
  }

  const combined =
    w.severity * severityNorm + w.age * ageNorm + w.distance * distanceNorm;

  return {
    score: Number((Math.max(0, Math.min(1, combined)) * 100).toFixed(1)),
    distanceMeters,
    breakdown: {
      severity: Number(severityNorm.toFixed(3)),
      age: Number(ageNorm.toFixed(3)),
      distance: Number(distanceNorm.toFixed(3)),
    },
  };
}

function switchSeverityBase(severity: Severity | null): number {
  switch (severity) {
    case "URGENTE":
      return 0.85;
    case "NECESITA_AYUDA":
      return 0.6;
    case "ESTABLE":
      return 0.25;
    default:
      return 0.4;
  }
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
