import { Prisma, type PrismaClient } from "@prisma/client";
import { NotFoundError } from "../../domain/errors";
import type { Report, ReportNote } from "../../domain/report";
import type {
  NewReport,
  ParentCaseUpdate,
  ReportRepositoryPort,
  ReportWithLastNote,
  RescuerReportFilter,
  StatusChange,
} from "../../application/ports/ReportRepositoryPort";

export class PrismaReportRepository implements ReportRepositoryPort {
  constructor(private readonly prisma: PrismaClient) {}

  findById(id: string): Promise<Report | null> {
    return this.prisma.report.findUnique({ where: { id } });
  }

  findByTrackingCode(trackingCode: string): Promise<Report | null> {
    return this.prisma.report.findUnique({ where: { trackingCode } });
  }

  findByPhotoUrl(photoUrl: string): Promise<Report | null> {
    return this.prisma.report.findUnique({ where: { photoUrl } });
  }

  async reassignOwner(fromUserId: string, toUserId: string): Promise<number> {
    const { count } = await this.prisma.report.updateMany({
      where: { userId: fromUserId },
      data: { userId: toUserId },
    });
    return count;
  }

  async trackingCodeExists(trackingCode: string): Promise<boolean> {
    const found = await this.prisma.report.findUnique({
      where: { trackingCode },
      select: { id: true },
    });
    return found !== null;
  }

  create(data: NewReport, parent?: ParentCaseUpdate): Promise<Report> {
    return this.prisma.$transaction(async (tx) => {
      const created = await tx.report.create({ data });
      if (parent) {
        // `linked_reports_count` lo recalcula el trigger refresh_linked_reports_count.
        await tx.report.update({
          where: { id: parent.id },
          data: {
            severity: parent.severity,
            conditions: parent.conditions,
          },
        });
      }
      return created;
    });
  }

  listByUser(userId: string): Promise<Report[]> {
    return this.prisma.report.findMany({
      where: { userId },
      orderBy: { createdAt: "desc" },
    });
  }

  async listCases(filter: RescuerReportFilter): Promise<ReportWithLastNote[]> {
    // Los reportes asociados (RF06) no duplican la alerta operativa.
    const where: Prisma.ReportWhereInput = { parentReportId: null };
    if (filter.verificationStatus) where.verificationStatus = filter.verificationStatus;
    if (filter.statuses) where.status = { in: filter.statuses };

    const reports = await this.prisma.report.findMany({
      where,
      orderBy: { createdAt: "desc" },
      include: { notes: { orderBy: { createdAt: "desc" }, take: 1 } },
    });
    return reports.map(({ notes, ...report }) => ({ ...report, lastNote: notes[0] ?? null }));
  }

  listNotes(reportId: string): Promise<ReportNote[]> {
    return this.prisma.reportNote.findMany({
      where: { reportId },
      orderBy: { createdAt: "asc" },
    });
  }

  async changeStatus(change: StatusChange): Promise<Report> {
    try {
      const [updated] = await this.prisma.$transaction([
        this.prisma.report.update({
          where: { id: change.reportId },
          data: {
            status: change.status,
            ...(change.verificationStatus ? { verificationStatus: change.verificationStatus } : {}),
            ...(change.discardReason ? { discardReason: change.discardReason } : {}),
          },
        }),
        this.prisma.reportNote.create({
          data: {
            reportId: change.reportId,
            authorId: change.authorId,
            status: change.status,
            note: change.note,
          },
        }),
      ]);
      return updated;
    } catch (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2025") {
        throw new NotFoundError("Reporte no encontrado.");
      }
      throw error;
    }
  }
}
