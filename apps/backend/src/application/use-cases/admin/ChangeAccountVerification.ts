import { NotFoundError, ValidationError } from "../../../domain/errors";
import { requiresVerification, toPublicUser } from "../../../domain/user";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";

/** RF01: el administrador verifica (ACTIVO) o retira la verificación (PENDIENTE_VERIFICACION). */
export class ChangeAccountVerification {
  constructor(private readonly users: UserRepositoryPort) {}

  async execute(input: { accountId: string; status: unknown }) {
    if (input.status !== "ACTIVO" && input.status !== "PENDIENTE_VERIFICACION") {
      throw new ValidationError("Estado no válido. Usa ACTIVO o PENDIENTE_VERIFICACION.");
    }
    const target = await this.users.findById(input.accountId);
    if (!target || !requiresVerification(target.role)) {
      throw new NotFoundError("Cuenta de rescatista o fundación no encontrada.");
    }
    const updated = await this.users.update(target.id, { status: input.status });
    return {
      message:
        input.status === "ACTIVO"
          ? `${updated.name} fue verificado y ya puede usar el panel de rescate.`
          : `Se retiró la verificación de ${updated.name}.`,
      account: toPublicUser(updated),
    };
  }
}
