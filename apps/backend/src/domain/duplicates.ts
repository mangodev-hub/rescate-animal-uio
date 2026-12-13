// RF06 (HU06): puntuación de posibles duplicados. Dominio puro: la base de datos solo
// preselecciona reportes cercanos y recientes; aquí se aplican Haversine y coseno.
import { cosineSimilarity, haversineMeters } from "./similarity";

export interface DuplicateQuery {
  latitude: number;
  longitude: number;
  description?: string | null;
}

/** Reporte activo cercano devuelto por la preselección espacio-temporal. */
export interface NearbyReport {
  id: string;
  description: string | null;
  photoUrl: string;
  sector: string | null;
  severity: string | null;
  status: string;
  createdAt: Date;
  latitude: number;
  longitude: number;
  linkedReportsCount: number;
}

/**
 * Posible caso duplicado expuesto por `/reports/check-duplicates`.
 * No incluye `trackingCode` para no revelar códigos de seguimiento de otros reportes (HU08).
 */
export interface DuplicateCandidate {
  id: string;
  description: string | null;
  photoUrl: string;
  sector: string | null;
  severity: string | null;
  status: string;
  createdAt: Date;
  distanceMeters: number;
  /** Similitud del coseno entre descripciones (0–1) o `null` si no es comparable. */
  textSimilarity: number | null;
  /** Puntaje combinado (0–1) usado para ordenar candidatos. */
  score: number;
  linkedReportsCount: number;
}

export interface DuplicateRules {
  radiusMeters: number;
  windowHours: number;
  /** Si ambas descripciones son comparables y la similitud es menor, se descarta el candidato. */
  minTextSimilarity: number;
  maxResults: number;
}

/**
 * Filtra por distancia de Haversine (radio) y ventana de tiempo, descarta descripciones
 * claramente distintas (coseno) y ordena por un puntaje de cercanía, recencia y texto.
 */
export function rankDuplicateCandidates(
  query: DuplicateQuery,
  reports: NearbyReport[],
  rules: DuplicateRules,
  now = Date.now(),
): DuplicateCandidate[] {
  const windowMs = rules.windowHours * 60 * 60 * 1000;
  const candidates: DuplicateCandidate[] = [];

  for (const report of reports) {
    const age = now - report.createdAt.getTime();
    if (age > windowMs) continue;

    const distanceMeters = haversineMeters(
      query.latitude,
      query.longitude,
      report.latitude,
      report.longitude,
    );
    if (distanceMeters > rules.radiusMeters) continue;

    const textSimilarity =
      query.description && report.description
        ? cosineSimilarity(query.description, report.description)
        : null;
    if (textSimilarity !== null && textSimilarity < rules.minTextSimilarity) continue;

    const proximity = 1 - distanceMeters / rules.radiusMeters;
    const recency = 1 - Math.max(0, age) / windowMs;
    // Sin texto comparable se reparte el peso entre cercanía y recencia.
    const score =
      textSimilarity === null
        ? 0.6 * proximity + 0.4 * recency
        : 0.4 * proximity + 0.25 * recency + 0.35 * textSimilarity;

    candidates.push({
      id: report.id,
      description: report.description,
      photoUrl: report.photoUrl,
      sector: report.sector,
      severity: report.severity,
      status: report.status,
      createdAt: report.createdAt,
      distanceMeters: Math.round(distanceMeters),
      textSimilarity: textSimilarity === null ? null : Number(textSimilarity.toFixed(3)),
      score: Number(Math.max(0, Math.min(1, score)).toFixed(3)),
      linkedReportsCount: report.linkedReportsCount,
    });
  }

  return candidates.sort((a, b) => b.score - a.score).slice(0, rules.maxResults);
}

/** Clave canónica ordenada para persistir pares descartados sin duplicar A-B / B-A. */
export function canonicalPairKey(idA: string, idB: string): [string, string] {
  return idA < idB ? [idA, idB] : [idB, idA];
}

export interface DuplicatePairSummary {
  id: string;
  trackingCode: string;
  description: string | null;
  photoUrl: string;
  sector: string | null;
  severity: string | null;
  status: string;
  createdAt: Date;
  linkedReportsCount: number;
}

export interface DuplicatePair {
  reportA: DuplicatePairSummary;
  reportB: DuplicatePairSummary;
  distanceMeters: number;
  timeDiffMinutes: number;
  textSimilarity: number | null;
  score: number;
}

export type ActiveComparableReport = NearbyReport & {
  trackingCode: string;
};

/**
 * HU10: detecta pares de casos principales activos que podrían corresponder
 * al mismo animal según distancia de Haversine, ventana de tiempo y similitud
 * del coseno, excluyendo pares ya marcados como «Son distintos».
 */
export function findDuplicatePairs(
  reports: ActiveComparableReport[],
  rules: Pick<DuplicateRules, "radiusMeters" | "windowHours" | "minTextSimilarity">,
  dismissedPairKeys: Set<string>,
): DuplicatePair[] {
  const windowMs = rules.windowHours * 60 * 60 * 1000;
  const pairs: DuplicatePair[] = [];

  for (let i = 0; i < reports.length; i++) {
    for (let j = i + 1; j < reports.length; j++) {
      const first = reports[i];
      const second = reports[j];
      const [keyA, keyB] = canonicalPairKey(first.id, second.id);
      if (dismissedPairKeys.has(`${keyA}::${keyB}`)) continue;

      const timeDiffMs = Math.abs(first.createdAt.getTime() - second.createdAt.getTime());
      if (timeDiffMs > windowMs) continue;

      const distanceMeters = haversineMeters(
        first.latitude,
        first.longitude,
        second.latitude,
        second.longitude,
      );
      if (distanceMeters > rules.radiusMeters) continue;

      const textSimilarity =
        first.description && second.description
          ? cosineSimilarity(first.description, second.description)
          : null;
      if (textSimilarity !== null && textSimilarity < rules.minTextSimilarity) continue;

      const proximity = 1 - distanceMeters / rules.radiusMeters;
      const recency = 1 - timeDiffMs / windowMs;
      const score =
        textSimilarity === null
          ? 0.6 * proximity + 0.4 * recency
          : 0.4 * proximity + 0.25 * recency + 0.35 * textSimilarity;

      // El reporte más antiguo va primero (caso principal sugerido).
      const [older, newer] =
        first.createdAt.getTime() <= second.createdAt.getTime()
          ? [first, second]
          : [second, first];

      pairs.push({
        reportA: {
          id: older.id,
          trackingCode: older.trackingCode,
          description: older.description,
          photoUrl: older.photoUrl,
          sector: older.sector,
          severity: older.severity,
          status: older.status,
          createdAt: older.createdAt,
          linkedReportsCount: older.linkedReportsCount,
        },
        reportB: {
          id: newer.id,
          trackingCode: newer.trackingCode,
          description: newer.description,
          photoUrl: newer.photoUrl,
          sector: newer.sector,
          severity: newer.severity,
          status: newer.status,
          createdAt: newer.createdAt,
          linkedReportsCount: newer.linkedReportsCount,
        },
        distanceMeters: Math.round(distanceMeters),
        timeDiffMinutes: Math.round(timeDiffMs / 60_000),
        textSimilarity: textSimilarity === null ? null : Number(textSimilarity.toFixed(3)),
        score: Number(Math.max(0, Math.min(1, score)).toFixed(3)),
      });
    }
  }

  return pairs.sort((a, b) => b.score - a.score);
}
