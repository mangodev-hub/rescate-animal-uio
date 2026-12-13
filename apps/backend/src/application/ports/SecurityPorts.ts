import type { AccountStatus, Role } from "../../domain/user";

/** Identidad probada por un access token válido de Supabase Auth. */
export interface VerifiedIdentity {
  /** `auth.users.id` */
  sub: string;
  email: string | null;
  /** Sesión anónima de Supabase (reporte sin cuenta, RF02). */
  isAnonymous: boolean;
}

/**
 * RF01: verifica los JWT que emite Supabase Auth (firma, emisor, audiencia y expiración).
 * Devuelve `null` si el token no es válido.
 */
export interface AccessTokenVerifierPort {
  verify(token: string): Promise<VerifiedIdentity | null>;
}

/** Usuario de la petición: identidad del token + rol y estado ACTUALES de su perfil. */
export interface SessionClaims {
  sub: string;
  email: string | null;
  role: Role;
  status: AccountStatus;
  isAnonymous: boolean;
}

/** Operaciones administrativas sobre la identidad en Supabase Auth (p. ej. baja de cuenta). */
export interface AccountAdminPort {
  deleteUser(userId: string): Promise<void>;
}
