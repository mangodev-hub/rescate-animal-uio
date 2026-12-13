import { ValidationError } from "../../../domain/errors";
import { cleanText, parseLatitude, parseLongitude } from "../../../domain/report";
import type { DuplicateCandidate, DuplicateDetectionPort } from "../../ports/DuplicateDetectionPort";
import type { SystemConfigPort } from "../../ports/SystemConfigPort";

export interface CheckDuplicatesResult {
  candidates: DuplicateCandidate[];
  radiusMeters: number;
  windowHours: number;
  windowMinutes: number;
}

/**
 * RF06: busca reportes cercanos (Haversine) y recientes (ventana configurable),
 * ordenados también por similitud del coseno de las descripciones. Usa la
 * configuración vigente guardada por el administrador (HU12).
 */
export class CheckDuplicates {
  constructor(
    private readonly duplicates: DuplicateDetectionPort,
    private readonly defaults: { radiusMeters: number; windowHours: number },
    private readonly configPort?: SystemConfigPort,
  ) {}

  async execute(input: {
    latitude: unknown;
    longitude: unknown;
    description?: unknown;
  }): Promise<CheckDuplicatesResult> {
    const latitude = parseLatitude(input.latitude);
    const longitude = parseLongitude(input.longitude);
    if (latitude === null || longitude === null) {
      throw new ValidationError("Latitud y longitud válidas son obligatorias.");
    }

    const cfg = this.configPort ? await this.configPort.get() : null;
    const radiusMeters = cfg?.duplicateRadiusMeters ?? this.defaults.radiusMeters;
    const windowMinutes = cfg?.duplicateWindowMinutes ?? Math.round(this.defaults.windowHours * 60);
    const windowHours = Number((windowMinutes / 60).toFixed(2));
    const minTextSimilarity = cfg?.duplicateMinTextSimilarity;

    const candidates = await this.duplicates.findCandidates(
      {
        latitude,
        longitude,
        description: cleanText(input.description, 1000),
      },
      {
        radiusMeters,
        windowHours,
        ...(minTextSimilarity !== undefined ? { minTextSimilarity } : {}),
      },
    );
    return { candidates, radiusMeters, windowHours, windowMinutes };
  }
}
