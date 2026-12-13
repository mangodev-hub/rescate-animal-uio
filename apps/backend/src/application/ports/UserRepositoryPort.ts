import type { AccountStatus, Role, User } from "../../domain/user";

export type UserChanges = Partial<
  Pick<User, "name" | "role" | "status" | "phone" | "coverageZone" | "profileCompleted">
>;

export interface ManagedAccount extends User {
  reportsCount: number;
}

export interface AccountListFilter {
  status?: AccountStatus;
  role?: Role;
  includeAll?: boolean;
}

/**
 * Perfiles de la app (RF01 / HU13). Las cuentas las crea Supabase Auth y el trigger
 * `on_auth_user_created_huellas` inserta el perfil; aquí se leen, actualizan y gestionan.
 */
export interface UserRepositoryPort {
  findById(id: string): Promise<User | null>;
  /** Lanza `NotFoundError` si el perfil no existe. */
  update(id: string, changes: UserChanges): Promise<User>;
  /** Cuentas de rescatistas y fundaciones (o todas cuando `includeAll` es `true`). */
  listVerifiable(status?: AccountStatus): Promise<ManagedAccount[]>;
  listAccounts(filter?: AccountListFilter): Promise<ManagedAccount[]>;
}
