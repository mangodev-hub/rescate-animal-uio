import { Prisma, type PrismaClient } from "@prisma/client";
import { NotFoundError } from "../../domain/errors";
import type { Report, ReportNote, Severity } from "../../domain/report";
import type {
  NewReport,
  OperationalMetrics,
  ParentCaseUpdate,
  ReportRepositoryPort,
  ReportWithLastNote,
  RescuerReportFilter,
  StatusChange,
} from "../../application/ports/ReportRepositoryPort";
import { ACTIVE_STATUSES } from "../../domain/reportLifecycle";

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
    if (filter.assignedToId) where.assignedToId = filter.assignedToId;

    const reports = await this.prisma.report.findMany({
      where,
      orderBy: { createdAt: "desc" },
      include: {
        notes: { orderBy: { createdAt: "desc" }, take: 1 },
        assignedTo: { select: { name: true } },
      },
    });
    return reports.map(({ notes, assignedTo, ...report }) => ({
      ...report,
      assignedToName: assignedTo?.name ?? null,
      lastNote: notes[0] ?? null,
    }));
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

  async assignCase(reportId: string, rescuerId: string): Promise<Report> {
    const updated = await this.prisma.report.update({
      where: { id: reportId },
      data: { assignedToId: rescuerId, assignedAt: new Date() },
      include: { assignedTo: { select: { name: true } } },
    });
    const { assignedTo, ...rest } = updated;
    return { ...rest, assignedToName: assignedTo?.name ?? null };
  }

  addNote(input: {
    reportId: string;
    authorId: string;
    status: string;
    note: string;
  }): Promise<ReportNote> {
    return this.prisma.reportNote.create({
      data: {
        reportId: input.reportId,
        authorId: input.authorId,
        status: input.status,
        note: input.note,
      },
    });
  }

  mergeDuplicate(input: {
    duplicateId: string;
    targetId: string;
    severity: Severity | null;
    conditions: string[];
    authorId: string;
  }): Promise<Report> {
    return this.prisma.$transaction(async (tx) => {
      await tx.report.updateMany({
        where: { parentReportId: input.duplicateId },
        data: { parentReportId: input.targetId },
      });
      await tx.report.update({
        where: { id: input.duplicateId },
        data: { parentReportId: input.targetId },
      });
      const updated = await tx.report.update({
        where: { id: input.targetId },
        data: {
          severity: input.severity,
          conditions: input.conditions,
        },
      });
      await tx.reportNote.create({
        data: {
          reportId: input.targetId,
          authorId: input.authorId,
          status: updated.status,
          note: "Caso consolidado: se unió un reporte duplicado desde el panel de rescate.",
        },
      });
      return updated;
    });
  }

  async listDismissedDuplicatePairs(): Promise<Set<string>> {
    const rows = await this.prisma.dismissedDuplicatePair.findMany({
      select: { reportAId: true, reportBId: true },
    });
    return new Set(rows.map((r) => `${r.reportAId}::${r.reportBId}`));
  }

  async dismissDuplicatePair(
    reportAId: string,
    reportBId: string,
    userId: string,
  ): Promise<void> {
    await this.prisma.dismissedDuplicatePair.upsert({
      where: { reportAId_reportBId: { reportAId, reportBId } },
      update: { dismissedById: userId },
      create: { reportAId, reportBId, dismissedById: userId },
    });
  }

  async getOperationalMetrics(): Promise<OperationalMetrics> {
    const [
      totalCases,
      resolvedCases,
      detectedDuplicates,
      openCriticalAlerts,
      topZoneRows,
      avgRows,
    ] = await Promise.all([
      this.prisma.report.count({ where: { parentReportId: null } }),
      this.prisma.report.count({
        where: { parentReportId: null, status: { in: ["RESCATADO", "CERRADO", "RESUELTO"] } },
      }),
      this.prisma.report.count({ where: { parentReportId: { not: null } } }),
      this.prisma.report.count({
        where: {
          parentReportId: null,
          status: { in: ACTIVE_STATUSES },
          severity: "URGENTE",
          verificationStatus: { not: "DESCARTADO" },
        },
      }),
      this.prisma.$queryRaw<Array<{ sector: string; count: bigint }>>`
        SELECT COALESCE(NULLIF(TRIM(sector), ''), 'Sin sector') AS sector,
               COUNT(*)::bigint AS count
          FROM reports
         WHERE parent_report_id IS NULL
         GROUP BY 1
         ORDER BY count DESC
         LIMIT 5`,
      this.prisma.$queryRaw<Array<{ avg_minutes: number | null }>>`
        SELECT AVG(EXTRACT(EPOCH FROM (n.first_action - r.created_at)) / 60.0)::float8 AS avg_minutes
          FROM reports r
          JOIN (
            SELECT report_id, MIN(created_at) AS first_action
              FROM report_notes
             GROUP BY report_id
          ) n ON n.report_id = r.id
         WHERE r.parent_report_id IS NULL`,
    ]);

    const rawAvg = avgRows[0]?.avg_minutes;
    return {
      avgResponseMinutes:
        typeof rawAvg === "number" && Number.isFinite(rawAvg) ? Math.round(rawAvg) : null,
      resolvedCases,
      detectedDuplicates,
      openCriticalAlerts,
      totalCases,
      topZones: topZoneRows.map((z) => ({ sector: z.sector, count: Number(z.count) })),
    };
  }
}
