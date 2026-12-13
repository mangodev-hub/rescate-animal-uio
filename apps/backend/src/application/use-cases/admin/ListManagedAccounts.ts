import { ROLES, requiresVerification, toPublicUser, type AccountStatus, type Role } from "../../../domain/user";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";

/**
 * RF01 / HU13: el administrador lista rescatistas/fundaciones (por defecto) o
 * todos los usuarios registrados (`includeAll=true`), con filtro opcional por rol o estado.
 */
export class ListManagedAccounts {
  constructor(private readonly users: UserRepositoryPort) {}

  async execute(input: { status?: unknown; role?: unknown; includeAll?: unknown }) {
    const status =
      input.status === "PENDIENTE_VERIFICACION" || input.status === "ACTIVO"
        ? (input.status as AccountStatus)
        : undefined;
    const role =
      typeof input.role === "string" && (ROLES as readonly string[]).includes(input.role)
        ? (input.role as Role)
        : undefined;
    const includeAll =
      input.includeAll === true || input.includeAll === "true" || role === "CIUDADANO" || role === "ADMIN";

    const accounts = await this.users.listAccounts({ status, role, includeAll });
    return {
      accounts: accounts.map((account) => ({
        ...toPublicUser(account),
        reportsCount: account.reportsCount,
        requiresVerification: requiresVerification(account.role),
      })),
    };
  }
}
