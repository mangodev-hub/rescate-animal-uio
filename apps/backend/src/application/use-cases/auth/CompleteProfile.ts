import { ForbiddenError, UnauthorizedError, ValidationError } from "../../../domain/errors";
import {
  contactDetailsError,
  initialStatusFor,
  isSelfAssignableRole,
  toPublicUser,
  type Role,
} from "../../../domain/user";
import type { UserRepositoryPort } from "../../ports/UserRepositoryPort";
import { profileMessage, type ProfileResult } from "./GetCurrentProfile";

export interface CompleteProfileInput {
  userId: string;
  role?: unknown;
  phone?: unknown;
  coverageZone?: unknown;
  name?: unknown;
}

const text = (value: unknown, max: number) =>
  typeof value === "string" && value.trim() ? value.trim().slice(0, max) : null;

/**
 * RF01: elige el rol la primera vez que se ingresa con Google o Facebook (el registro
 * con correo ya lo envía). Rescatistas y fundaciones exigen teléfono y zona y quedan
 * PENDIENTE_VERIFICACION. Si el perfil ya estaba completo no cambia el rol: así nadie
 * puede pasar de ciudadano a rescatista verificado por su cuenta.
 */
export class CompleteProfile {
  constructor(private readonly users: UserRepositoryPort) {}

  async execute(input: CompleteProfileInput): Promise<ProfileResult> {
    const user = await this.users.findById(input.userId);
    if (!user) throw new UnauthorizedError("La cuenta ya no existe. Inicia sesión de nuevo.");
    if (user.isAnonymous) {
      throw new ForbiddenError("Crea una cuenta o inicia sesión para elegir un rol.");
    }
    if (user.profileCompleted) {
      return { message: profileMessage(user), user: toPublicUser(user) };
    }

    const role: Role = input.role === undefined || input.role === null ? "CIUDADANO" : (input.role as Role);
    if (!isSelfAssignableRole(role)) throw new ValidationError("Rol inválido.");
    const contactError = contactDetailsError(role, input.phone, input.coverageZone);
    if (contactError) throw new ValidationError(contactError);

    const needsContact = initialStatusFor(role) === "PENDIENTE_VERIFICACION";
    const updated = await this.users.update(user.id, {
      role,
      status: initialStatusFor(role),
      phone: needsContact ? text(input.phone, 30) : null,
      coverageZone: needsContact ? text(input.coverageZone, 120) : null,
      ...(text(input.name, 120) ? { name: text(input.name, 120)! } : {}),
      profileCompleted: true,
    });
    return {
      message:
        updated.status === "PENDIENTE_VERIFICACION"
          ? "Cuenta registrada en estado pendiente hasta su verificación."
          : "Cuenta registrada y activada exitosamente.",
      user: toPublicUser(updated),
    };
  }
}
