import { parseSystemConfigPatch } from "../../../domain/systemConfig";
import type { SystemConfigPort } from "../../ports/SystemConfigPort";

/** HU12: valida y persiste los parámetros de duplicados y priorización. */
export class UpdateSystemConfig {
  constructor(private readonly config: SystemConfigPort) {}

  async execute(input: { patch: Record<string, unknown>; adminId: string }) {
    const current = await this.config.get();
    const patch = parseSystemConfigPatch(input.patch, current);
    const updated = await this.config.update(patch, input.adminId);
    return {
      message: "Parámetros operativos actualizados correctamente.",
      config: updated,
    };
  }
}
