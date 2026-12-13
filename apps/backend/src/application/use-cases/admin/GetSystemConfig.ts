import type { SystemConfigPort } from "../../ports/SystemConfigPort";

/** HU12: lee los parámetros configurados de duplicados y priorización. */
export class GetSystemConfig {
  constructor(private readonly config: SystemConfigPort) {}

  async execute() {
    const config = await this.config.get();
    return { config };
  }
}
