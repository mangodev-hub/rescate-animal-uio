import { toPublicUser, type AccountStatus } from "../../../domain/user";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";

/** RF01: el administrador lista rescatistas y fundaciones (pendientes primero). */
export class ListManagedAccounts {
  constructor(private readonly users: UserRepositoryPort) {}

  async execute(input: { status?: unknown }) {
    const status =
      input.status === "PENDIENTE_VERIFICACION" || input.status === "ACTIVO"
        ? (input.status as AccountStatus)
        : undefined;
    const accounts = await this.users.listVerifiable(status);
    return {
      accounts: accounts.map((account) => ({
        ...toPublicUser(account),
        reportsCount: account.reportsCount,
      })),
    };
  }
}
