import type { AccountStatus, User } from "../../domain/user";

export type UserChanges = Partial<
  Pick<User, "name" | "role" | "status" | "phone" | "coverageZone" | "profileCompleted">
>;

export interface ManagedAccount extends User {
  reportsCount: number;
}

/**
 * Perfiles de la app (RF01). Las cuentas las crea Supabase Auth y el trigger
 * `on_auth_user_created_huellas` inserta el perfil; aquí solo se leen y actualizan.
 */
export interface UserRepositoryPort {
  findById(id: string): Promise<User | null>;
  /** Lanza `NotFoundError` si el perfil no existe. */
  update(id: string, changes: UserChanges): Promise<User>;
  /** Cuentas de rescatistas y fundaciones para el panel del administrador. */
  listVerifiable(status?: AccountStatus): Promise<ManagedAccount[]>;
}
