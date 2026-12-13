// RF01 (HU01): reglas de cuentas, roles y verificación. Dominio puro.
//
// La identidad (correo, contraseña con bcrypt, verificación del correo, Google/Facebook
// y sesiones anónimas) la gestiona Supabase Auth. Aquí vive el perfil de la app:
// rol, estado de verificación del rescatista y datos de contacto.

export const ROLES = ["CIUDADANO", "RESCATISTA", "FUNDACION", "ADMIN"] as const;
export type Role = (typeof ROLES)[number];

export const ACCOUNT_STATUSES = ["ACTIVO", "PENDIENTE_VERIFICACION"] as const;
export type AccountStatus = (typeof ACCOUNT_STATUSES)[number];

/** Nadie puede autoasignarse ADMIN: esa cuenta se promueve desde la base (ver docs). */
export const SELF_ASSIGNABLE_ROLES: readonly Role[] = ["CIUDADANO", "RESCATISTA", "FUNDACION"];

/** Roles que un administrador debe verificar antes de usar el panel de rescate. */
export const VERIFIABLE_ROLES: readonly Role[] = ["RESCATISTA", "FUNDACION"];

/** Roles que pueden operar el panel de rescate (si además están ACTIVOS). */
export const RESCUER_ROLES: readonly Role[] = ["RESCATISTA", "FUNDACION", "ADMIN"];

export interface User {
  /** Mismo id que `auth.users.id` en Supabase. */
  id: string;
  /** `null` en las sesiones anónimas. */
  email: string | null;
  name: string;
  role: Role;
  status: AccountStatus;
  phone: string | null;
  coverageZone: string | null;
  /** email | google | facebook | anonymous */
  authProvider: string;
  isAnonymous: boolean;
  emailConfirmedAt: Date | null;
  /** `false` hasta que la persona elige su rol (p. ej. primer ingreso con Google). */
  profileCompleted: boolean;
  createdAt: Date;
}

export interface PublicUser {
  id: string;
  name: string;
  email: string | null;
  role: Role;
  status: AccountStatus;
  phone: string | null;
  coverageZone: string | null;
  authProvider: string;
  isAnonymous: boolean;
  emailVerified: boolean;
  profileCompleted: boolean;
  createdAt: Date;
}

export const isSelfAssignableRole = (value: unknown): value is Role =>
  typeof value === "string" && (SELF_ASSIGNABLE_ROLES as readonly string[]).includes(value);

export const requiresVerification = (role: Role) => VERIFIABLE_ROLES.includes(role);

export const initialStatusFor = (role: Role): AccountStatus =>
  requiresVerification(role) ? "PENDIENTE_VERIFICACION" : "ACTIVO";

export const isVerifiedRescuer = (user: { role: string; status: string }) =>
  (RESCUER_ROLES as readonly string[]).includes(user.role) && user.status === "ACTIVO";

/** RF01: rescatistas y fundaciones deben dar teléfono y zona de atención. */
export function contactDetailsError(
  role: Role,
  phone: unknown,
  coverageZone: unknown,
): string | null {
  if (!requiresVerification(role)) return null;
  const hasPhone = typeof phone === "string" && phone.trim().length >= 7;
  const hasZone = typeof coverageZone === "string" && coverageZone.trim().length >= 3;
  return hasPhone && hasZone
    ? null
    : "Para rescatistas y fundaciones, se requiere un número de teléfono y un área de cobertura.";
}

export const toPublicUser = (user: User): PublicUser => ({
  id: user.id,
  name: user.name,
  email: user.email,
  role: user.role,
  status: user.status,
  phone: user.phone,
  coverageZone: user.coverageZone,
  authProvider: user.authProvider,
  isAnonymous: user.isAnonymous,
  emailVerified: user.emailConfirmedAt !== null,
  profileCompleted: user.profileCompleted,
  createdAt: user.createdAt,
});
