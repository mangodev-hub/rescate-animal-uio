import { canonicalPairKey } from "../../../domain/duplicates";
import { NotFoundError, ValidationError } from "../../../domain/errors";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * HU10: descarta una sugerencia de posible duplicado («Son distintos») para no
 * volver a mostrar el par en la pestaña «Posibles duplicados».
 */
export class DismissDuplicatePair {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: {
    reportAId: unknown;
    reportBId: unknown;
    userId: string;
  }) {
    if (
      typeof input.reportAId !== "string" ||
      typeof input.reportBId !== "string" ||
      !input.reportAId.trim() ||
      !input.reportBId.trim()
    ) {
      throw new ValidationError("Debes indicar ambos reportes del par.");
    }
    if (input.reportAId.trim() === input.reportBId.trim()) {
      throw new ValidationError("Los dos identificadores deben ser distintos.");
    }

    const [a, b] = await Promise.all([
      this.reports.findById(input.reportAId.trim()),
      this.reports.findById(input.reportBId.trim()),
    ]);
    if (!a || !b) {
      throw new NotFoundError("Uno de los reportes indicados no existe.");
    }

    const [firstId, secondId] = canonicalPairKey(a.id, b.id);
    await this.reports.dismissDuplicatePair(firstId, secondId, input.userId);
    return { message: "Sugerencia descartada: los reportes se mantendrán separados." };
  }
}
