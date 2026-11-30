import dotenv from "dotenv";

dotenv.config();

const required = (name: string, hint: string) => {
  const value = process.env[name]?.trim();
  if (!value) throw new Error(`Falta ${name} en el entorno (.env). ${hint}`);
  return value;
};

const list = (value: string | undefined) =>
  (value ?? "")
    .split(",")
    .map((item) => item.trim())
    .filter(Boolean);

const numberFromEnv = (name: string, fallback: number) => {
  const value = Number(process.env[name]);
  return Number.isFinite(value) && value > 0 ? value : fallback;
};

const port = process.env.PORT || "3000";
const isProduction = process.env.NODE_ENV === "production";

const corsOrigins = list(process.env.CORS_ORIGIN || "http://localhost:5173,http://localhost:8080");

// En desarrollo, `flutter run` puede abrir la app en cualquier puerto de localhost.
const LOCALHOST_ORIGIN = /^https?:\/\/(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$/;

/** Orígenes de la lista CORS_ORIGIN, más cualquier localhost fuera de producción. */
const isAllowedOrigin = (origin: string) =>
  corsOrigins.includes(origin) || (!isProduction && LOCALHOST_ORIGIN.test(origin));

// Supabase: Auth (JWT verificados con JWKS) y Storage (fotos). La base va por DATABASE_URL.
const supabase = {
  url: required(
    "SUPABASE_URL",
    "Usa la URL del proyecto, p. ej. https://lcmgopunwrtdhuxdwfjk.supabase.co",
  ).replace(/\/+$/, ""),
  /** Secret key (sb_secret_…). Sin ella las fotos se guardan en local (solo desarrollo). */
  secretKey: process.env.SUPABASE_SECRET_KEY?.trim() || undefined,
  bucket: process.env.SUPABASE_STORAGE_BUCKET?.trim() || "reportes",
};

// RF06 (HU06): parámetros configurables de detección de duplicados.
const duplicates = {
  radiusMeters: numberFromEnv("DUPLICATE_RADIUS_METERS", 300),
  windowHours: numberFromEnv("DUPLICATE_WINDOW_HOURS", 48),
  minTextSimilarity: Number(process.env.DUPLICATE_MIN_TEXT_SIMILARITY ?? 0.1),
  maxResults: numberFromEnv("DUPLICATE_MAX_RESULTS", 3),
};

// RF02: control de subidas repetidas de fotos.
const uploads = {
  ttlMinutes: numberFromEnv("PHOTO_TTL_MINUTES", 120),
  maxPendingPerHour: numberFromEnv("MAX_PENDING_PHOTOS_PER_HOUR", 10),
  cleanupIntervalMinutes: numberFromEnv("PHOTO_CLEANUP_INTERVAL_MINUTES", 15),
};

/**
 * Detrás de un proxy (Render, Railway, Nginx, túnel) Express debe confiar en él para
 * leer la IP real del cliente; si no, todos comparten el mismo límite por IP.
 * Ej.: TRUST_PROXY=1 (un salto).
 */
const trustProxy = (() => {
  const raw = process.env.TRUST_PROXY?.trim();
  if (!raw) return false;
  if (raw === "true") return true;
  const hops = Number(raw);
  return Number.isInteger(hops) && hops >= 0 ? hops : raw;
})();

export const config = {
  port,
  isProduction,
  corsOrigins,
  isAllowedOrigin,
  supabase,
  duplicates,
  uploads,
  trustProxy,
} as const;
