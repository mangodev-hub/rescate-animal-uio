import type { PrismaClient } from "@prisma/client";
import type { SystemConfigPort } from "../../application/ports/SystemConfigPort";
import {
  DEFAULT_SYSTEM_CONFIG,
  type SystemConfig,
  type SystemConfigPatch,
} from "../../domain/systemConfig";

/** Persistencia de parámetros operativos en la tabla `system_config`. */
export class PrismaSystemConfigAdapter implements SystemConfigPort {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly defaults: Omit<SystemConfig, "updatedAt"> = DEFAULT_SYSTEM_CONFIG,
  ) {}

  async get(): Promise<SystemConfig> {
    const row = await this.prisma.systemConfig.findUnique({ where: { id: "default" } });
    if (row) return row;
    return this.prisma.systemConfig.upsert({
      where: { id: "default" },
      update: {},
      create: { id: "default", ...this.defaults },
    });
  }

  async update(patch: SystemConfigPatch, updatedById: string): Promise<SystemConfig> {
    return this.prisma.systemConfig.upsert({
      where: { id: "default" },
      update: { ...patch, updatedById },
      create: { id: "default", ...this.defaults, ...patch, updatedById },
    });
  }
}
