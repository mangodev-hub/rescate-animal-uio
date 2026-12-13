import { ValidationError } from "../../../domain/errors";
import type { PhotoUploadRepositoryPort } from "../../ports/PhotoPorts";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";
import type { AccessTokenVerifierPort } from "../../ports/SecurityPorts";

/**
 * RF02 (CA04): quien reportó sin cuenta (sesión anónima de Supabase) y luego inicia
 * sesión conserva sus reportes en «Mis casos». La prueba de que esos reportes son
 * suyos es el access token vigente de la sesión anónima.
 */
export class ClaimAnonymousReports {
  constructor(
    private readonly verifier: AccessTokenVerifierPort,
    private readonly reports: ReportRepositoryPort,
    private readonly uploads: PhotoUploadRepositoryPort,
  ) {}

  async execute(input: { userId: string; anonymousToken: unknown }) {
    if (typeof input.anonymousToken !== "string" || !input.anonymousToken.trim()) {
      throw new ValidationError("Falta el token de la sesión anónima.");
    }
    const identity = await this.verifier.verify(input.anonymousToken.trim());
    if (!identity || !identity.isAnonymous || identity.sub === input.userId) {
      throw new ValidationError("La sesión anónima no es válida o ya expiró.");
    }

    const claimed = await this.reports.reassignOwner(identity.sub, input.userId);
    await this.uploads.reassignUploader(identity.sub, input.userId);
    return {
      claimed,
      message:
        claimed === 0
          ? "No había reportes anónimos para vincular."
          : `Se vincularon ${claimed} reporte(s) a tu cuenta.`,
    };
  }
}
