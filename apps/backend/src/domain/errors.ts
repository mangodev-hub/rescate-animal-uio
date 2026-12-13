// Errores de negocio. El dominio no conoce HTTP: la capa web traduce cada `kind`
// a un código de estado (ver infrastructure/http/errorHandler.ts).

export type ErrorKind =
  | "VALIDATION"
  | "UNAUTHORIZED"
  | "FORBIDDEN"
  | "NOT_FOUND"
  | "CONFLICT"
  | "RATE_LIMITED"
  | "UNAVAILABLE";

export abstract class AppError extends Error {
  abstract readonly kind: ErrorKind;

  constructor(
    message: string,
    /** Datos extra seguros de exponer al cliente (p. ej. el estado de la cuenta). */
    readonly details?: Record<string, unknown>,
  ) {
    super(message);
    this.name = new.target.name;
  }
}

export class ValidationError extends AppError {
  readonly kind = "VALIDATION";
}

export class UnauthorizedError extends AppError {
  readonly kind = "UNAUTHORIZED";
}

export class ForbiddenError extends AppError {
  readonly kind = "FORBIDDEN";
}

export class NotFoundError extends AppError {
  readonly kind = "NOT_FOUND";
}

export class ConflictError extends AppError {
  readonly kind = "CONFLICT";
}

/** Un servicio externo no está configurado o no responde. */
export class UnavailableError extends AppError {
  readonly kind = "UNAVAILABLE";
}

/** Demasiadas peticiones de la misma persona (p. ej. fotos pendientes sin reportar). */
export class RateLimitedError extends AppError {
  readonly kind = "RATE_LIMITED";
}
