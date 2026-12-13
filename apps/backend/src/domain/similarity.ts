// Funciones puras usadas por la detección de duplicados (RF06 / HU06).

const EARTH_RADIUS_METERS = 6_371_000;

const toRadians = (degrees: number) => (degrees * Math.PI) / 180;

/** Distancia en metros entre dos coordenadas WGS84 (fórmula de Haversine). */
export function haversineMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number,
): number {
  const dLat = toRadians(lat2 - lat1);
  const dLng = toRadians(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRadians(lat1)) * Math.cos(toRadians(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * EARTH_RADIUS_METERS * Math.asin(Math.min(1, Math.sqrt(a)));
}

const STOPWORDS = new Set([
  "a", "al", "algo", "con", "de", "del", "el", "en", "es", "esta", "este", "esto",
  "hay", "la", "las", "le", "lo", "los", "me", "mi", "muy", "no", "o", "para", "pero",
  "por", "que", "se", "si", "sin", "su", "sus", "un", "una", "uno", "unos", "y", "ya",
  "cerca", "junto", "frente", "reporte", "rapido",
]);

/** Normaliza un texto en español a una lista de términos útiles. */
export function tokenize(text: string): string[] {
  return text
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .replace(/[^a-z0-9ñ\s]/g, " ")
    .split(/\s+/)
    .filter((token) => token.length > 2 && !STOPWORDS.has(token))
    // Reducción simple de plurales: «perros» → «perro», «cafes» → «cafe».
    .map((token) => (token.length > 4 && token.endsWith("s") ? token.slice(0, -1) : token));
}

function termFrequency(tokens: string[]): Map<string, number> {
  const freq = new Map<string, number>();
  for (const token of tokens) freq.set(token, (freq.get(token) ?? 0) + 1);
  return freq;
}

/**
 * Similitud del coseno entre dos descripciones usando vectores de frecuencia de términos.
 * Devuelve `null` cuando alguna descripción no tiene términos útiles (no comparable).
 */
export function cosineSimilarity(textA: string, textB: string): number | null {
  const a = termFrequency(tokenize(textA));
  const b = termFrequency(tokenize(textB));
  if (a.size === 0 || b.size === 0) return null;

  let dot = 0;
  for (const [term, weight] of a) dot += weight * (b.get(term) ?? 0);

  const norm = (vector: Map<string, number>) =>
    Math.sqrt([...vector.values()].reduce((sum, w) => sum + w * w, 0));

  return dot / (norm(a) * norm(b));
}
