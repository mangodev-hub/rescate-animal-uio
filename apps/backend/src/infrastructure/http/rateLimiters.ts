import type { RequestHandler } from "express";
import rateLimit from "express-rate-limit";

const limiter = (windowMs: number, max: number, error: string): RequestHandler =>
  rateLimit({
    windowMs,
    max,
    standardHeaders: true,
    legacyHeaders: false,
    message: { error },
  });

const passThrough: RequestHandler = (_req, _res, next) => next();

/** Límites por IP contra abuso, spam y enumeración de códigos o cuentas. */
export function createRateLimiters(enabled = true) {
  if (!enabled) {
    return {
      api: passThrough,
      upload: passThrough,
      report: passThrough,
      track: passThrough,
      duplicateCheck: passThrough,
      geocode: passThrough,
      auth: passThrough,
    };
  }
  return {
    // Tope general: frena scripts que recorren la API (paneles incluidos).
    api: limiter(60_000, 300, "Demasiadas peticiones en poco tiempo. Por favor espera un minuto."),
    // RF04: cada coordenada nueva consulta Nominatim (máx. 1 petición/s por su política).
    geocode: limiter(
      60_000,
      30,
      "Demasiadas consultas de ubicación en poco tiempo. Por favor espera un minuto.",
    ),
    // RF02/RF03: evita saturar la IA con subidas concurrentes.
    upload: limiter(
      60_000,
      10,
      "Has realizado demasiadas subidas en poco tiempo. Por favor espera un momento.",
    ),
    report: limiter(
      60_000,
      20,
      "Demasiados reportes enviados desde esta dirección. Por favor espera un minuto.",
    ),
    // RF08: dificulta la enumeración de códigos de seguimiento.
    track: limiter(60_000, 30, "Demasiadas consultas en poco tiempo. Por favor espera un minuto."),
    duplicateCheck: limiter(
      60_000,
      30,
      "Demasiadas verificaciones en poco tiempo. Por favor espera un minuto.",
    ),
    // RF01: completar perfil y vincular reportes. El login y el registro los limita Supabase Auth.
    auth: limiter(
      15 * 60_000,
      30,
      "Demasiados intentos en poco tiempo. Espera unos minutos e inténtalo de nuevo.",
    ),
  };
}

export type RateLimiters = ReturnType<typeof createRateLimiters>;
