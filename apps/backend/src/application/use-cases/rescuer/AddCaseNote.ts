import { ConflictError, NotFoundError, ValidationError } from "../../../domain/errors";
import { cleanText, linkedReportError } from "../../../domain/report";
import { FINAL_STATUSES } from "../../../domain/reportLifecycle";
import type { ReportRepositoryPort } from "../../ports/ReportRepositoryPort";

/**
 * HU11: registra una nota inmutable en la bitácora sin cambiar obligatoriamente
 * el estado actual del caso (visible en la consulta pública).
 */
export class AddCaseNote {
  constructor(private readonly reports: ReportRepositoryPort) {}

  async execute(input: { reportId: string; note: unknown; authorId: string }) {
    const cleanNote = cleanText(input.note, 500);
    if (!cleanNote || cleanNote.length < 3) {
      throw new ValidationError("Escribe una nota de al menos 3 caracteres para guardar en la bitácora.");
    }

    const existing = await this.reports.findById(input.reportId);
    if (!existing) throw new NotFoundError("Reporte no encontrado.");

    const linkedErr = linkedReportError(existing);
    if (linkedErr) throw new ConflictError(linkedErr);

    if (FINAL_STATUSES.includes(existing.status) || existing.verificationStatus === "DESCARTADO") {
      throw new ConflictError("El caso ya está cerrado y no admite nuevas notas.");
    }

    const saved = await this.reports.addNote({
      reportId: existing.id,
      authorId: input.authorId,
      status: existing.status,
      note: cleanNote,
    });
    return { message: "Nota guardada en la bitácora del caso.", note: saved };
  }
}
