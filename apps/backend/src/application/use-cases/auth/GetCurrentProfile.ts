import { UnauthorizedError } from "../../../domain/errors";
import { toPublicUser, type PublicUser, type User } from "../../../domain/user";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";

export interface ProfileResult {
  message: string;
  user: PublicUser;
}

export const profileMessage = (user: User) =>
  !user.profileCompleted
    ? "Elige cómo usarás Huellas UIO para terminar tu registro."
    : user.status === "PENDIENTE_VERIFICACION"
      ? "Tu cuenta está pendiente de verificación."
      : "Sesión iniciada correctamente.";

/**
 * RF01: perfil del usuario autenticado con su rol y estado ACTUALES. Así un
 * rescatista recién verificado accede al panel sin cerrar sesión.
 */
export class GetCurrentProfile {
  constructor(private readonly users: UserRepositoryPort) {}

  async execute(userId: string): Promise<ProfileResult> {
    const user = await this.users.findById(userId);
    if (!user) throw new UnauthorizedError("La cuenta ya no existe. Inicia sesión de nuevo.");
    return { message: profileMessage(user), user: toPublicUser(user) };
  }
}
