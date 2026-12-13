import type { SystemConfig, SystemConfigPatch } from "../../domain/systemConfig";

/** HU12: persistencia de parámetros operativos configurados por el administrador. */
export interface SystemConfigPort {
  get(): Promise<SystemConfig>;
  update(patch: SystemConfigPatch, updatedById: string): Promise<SystemConfig>;
}
