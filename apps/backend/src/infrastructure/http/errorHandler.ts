import type { ErrorRequestHandler } from "express";
import multer from "multer";
import { AppError, type ErrorKind } from "../../domain/errors";

const STATUS_BY_KIND: Record<ErrorKind, number> = {
  VALIDATION: 400,
  UNAUTHORIZED: 401,
  FORBIDDEN: 403,
  NOT_FOUND: 404,
  CONFLICT: 409,
  RATE_LIMITED: 429,
  UNAVAILABLE: 503,
};

/**
 * Traduce errores del dominio a respuestas HTTP `{ error }`. Los errores inesperados
 * se registran en el servidor y el cliente solo recibe un mensaje genérico.
 */
export const errorHandler: ErrorRequestHandler = (error, _req, res, _next) => {
  if (error instanceof AppError) {
    res.status(STATUS_BY_KIND[error.kind]).json({ error: error.message, ...error.details });
    return;
  }
  if (error instanceof multer.MulterError) {
    const message =
      error.code === "LIMIT_FILE_SIZE"
        ? "La imagen supera el tamaño máximo de 8 MB."
        : "No se pudo procesar el archivo adjunto.";
    res.status(400).json({ error: message });
    return;
  }
  // JSON mal formado en el cuerpo de la petición.
  if (error?.type === "entity.parse.failed") {
    res.status(400).json({ error: "El cuerpo de la petición no es un JSON válido." });
    return;
  }
  console.error("Error no controlado:", error);
  res.status(500).json({ error: "Error interno del servidor." });
};
