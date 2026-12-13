import { ValidationError } from "./errors";

/**
 * HU09 / HU10 / HU12: parámetros operativos de detección de duplicados y
 * pesos del algoritmo de priorización multicriterio.
 */
export interface SystemConfig {
  duplicateRadiusMeters: number;
  duplicateWindowMinutes: number;
  duplicateMinTextSimilarity: number;
  weightSeverity: number;
  weightAge: number;
  weightDistance: number;
  updatedAt: Date;
}

export type SystemConfigPatch = Partial<
  Omit<SystemConfig, "updatedAt">
>;

export const DEFAULT_SYSTEM_CONFIG: Omit<SystemConfig, "updatedAt"> = {
  duplicateRadiusMeters: 300,
  duplicateWindowMinutes: 2880, // 48 horas
  duplicateMinTextSimilarity: 0.1,
  weightSeverity: 0.55,
  weightAge: 0.25,
  weightDistance: 0.2,
};

function readNumber(value: unknown, label: string, min: number, max: number): number {
  const num = Number(value);
  if (!Number.isFinite(num) || num < min || num > max) {
    throw new ValidationError(`${label} debe estar entre ${min} y ${max}.`);
  }
  return num;
}

/**
 * Valida una actualización parcial o total de configuración del sistema (HU12).
 * Si se envían pesos de priorización, exige valores no negativos y los normaliza
 * para garantizar `w1 + w2 + w3 = 1`.
 */
export function parseSystemConfigPatch(
  input: Record<string, unknown>,
  current: Omit<SystemConfig, "updatedAt"> = DEFAULT_SYSTEM_CONFIG,
): SystemConfigPatch {
  const patch: SystemConfigPatch = {};

  if (input.duplicateRadiusMeters !== undefined) {
    patch.duplicateRadiusMeters = Math.round(
      readNumber(input.duplicateRadiusMeters, "El radio de distancia (m)", 20, 10_000),
    );
  }
  if (input.duplicateWindowMinutes !== undefined) {
    patch.duplicateWindowMinutes = Math.round(
      readNumber(input.duplicateWindowMinutes, "La ventana de tiempo (min)", 5, 43_200),
    );
  }
  if (input.duplicateMinTextSimilarity !== undefined) {
    patch.duplicateMinTextSimilarity = Number(
      readNumber(input.duplicateMinTextSimilarity, "El umbral de similitud", 0, 1).toFixed(3),
    );
  }

  const hasWeights =
    input.weightSeverity !== undefined ||
    input.weightAge !== undefined ||
    input.weightDistance !== undefined;

  if (hasWeights) {
    const rawSeverity =
      input.weightSeverity !== undefined
        ? readNumber(input.weightSeverity, "El peso de gravedad", 0, 100)
        : current.weightSeverity;
    const rawAge =
      input.weightAge !== undefined
        ? readNumber(input.weightAge, "El peso de antigüedad", 0, 100)
        : current.weightAge;
    const rawDistance =
      input.weightDistance !== undefined
        ? readNumber(input.weightDistance, "El peso de distancia", 0, 100)
        : current.weightDistance;

    const sum = rawSeverity + rawAge + rawDistance;
    if (sum <= 0) {
      throw new ValidationError("Al menos un peso de priorización debe ser mayor que cero.");
    }
    const wSeverity = Number((rawSeverity / sum).toFixed(4));
    const wAge = Number((rawAge / sum).toFixed(4));
    const wDistance = Number((1 - wSeverity - wAge).toFixed(4));

    patch.weightSeverity = wSeverity;
    patch.weightAge = wAge;
    patch.weightDistance = Math.max(0, wDistance);
  }

  if (Object.keys(patch).length === 0) {
    throw new ValidationError("No se enviaron parámetros para actualizar.");
  }
  return patch;
}
