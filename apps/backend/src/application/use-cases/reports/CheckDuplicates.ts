import { ValidationError } from "../../../domain/errors";
import { cleanText, parseLatitude, parseLongitude } from "../../../domain/report";
import type { DuplicateCandidate, DuplicateDetectionPort } from "../../ports/DuplicateDetectionPort";

export interface CheckDuplicatesResult {
  candidates: DuplicateCandidate[];
  radiusMeters: number;
  windowHours: number;
}

/**
 * RF06: busca reportes cercanos (Haversine) y recientes (ventana configurable),
 * ordenados también por similitud del coseno de las descripciones.
 */
export class CheckDuplicates {
  constructor(
    private readonly duplicates: DuplicateDetectionPort,
    private readonly settings: { radiusMeters: number; windowHours: number },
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
    const candidates = await this.duplicates.findCandidates({
      latitude,
      longitude,
      description: cleanText(input.description, 1000),
    });
    return { candidates, ...this.settings };
  }
}
