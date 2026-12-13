import { ConflictError, NotFoundError, ValidationError } from "../../../domain/errors";
import { ROLES, requiresVerification, toPublicUser, type Role } from "../../../domain/user";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";

/**
 * HU13: permite al administrador editar el rol de un usuario registrado.
 * Impide que el propio administrador se quite su rol ADMIN accidentalmente.
 */
export class UpdateAccountRole {
  constructor(private readonly users: UserRepositoryPort) {}

  async execute(input: { accountId: string; role: unknown; adminId: string }) {
    if (typeof input.role !== "string" || !(ROLES as readonly string[]).includes(input.role)) {
      throw new ValidationError("Rol no válido. Usa CIUDADANO, RESCATISTA, FUNDACION o ADMIN.");
    }
    const nextRole = input.role as Role;
    const target = await this.users.findById(input.accountId);
    if (!target || target.isAnonymous) {
      throw new NotFoundError("Cuenta no encontrada.");
    }
    if (target.id === input.adminId && nextRole !== "ADMIN") {
      throw new ConflictError("No puedes cambiar tu propio rol de Administrador.");
    }

    const nextStatus = requiresVerification(nextRole) ? target.status : "ACTIVO";
    const updated = await this.users.update(target.id, {
      role: nextRole,
      status: nextStatus,
      profileCompleted: true,
    });
    return {
      message: `Rol de ${updated.name || updated.email || 'la cuenta'} actualizado a ${nextRole}.`,
      account: toPublicUser(updated),
    };
  }
}
