import { ForbiddenError, NotFoundError } from "../../../domain/errors";
import type { AccountAdminPort } from "../../ports/SecurityPorts";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";

/**
 * RF01: da de baja definitivamente la cuenta del usuario autenticado en Supabase Auth.
 * La eliminación en `auth.users` dispara `ON DELETE CASCADE` en `public.users` y
 * `ON DELETE SET NULL` en `reports`, conservando los reportes de rescate anonimizados.
 */
export class DeleteMyAccount {
  constructor(
    private readonly users: UserRepositoryPort,
    private readonly accountAdmin: AccountAdminPort,
  ) {}

  async execute(userId: string): Promise<{ message: string }> {
    const user = await this.users.findById(userId);
    if (!user) throw new NotFoundError("La cuenta no existe.");
    if (user.isAnonymous) {
      throw new ForbiddenError("Necesitas una cuenta registrada para esta acción.");
    }
    await this.accountAdmin.deleteUser(userId);
    return { message: "Tu cuenta fue eliminada." };
  }
}
