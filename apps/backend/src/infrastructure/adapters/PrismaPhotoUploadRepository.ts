import type { PrismaClient } from "@prisma/client";
import type {
  NewPhotoUpload,
  PhotoUpload,
  PhotoUploadRepositoryPort,
} from "../../application/ports/PhotoPorts";

/** Tabla `photo_uploads` en Supabase. */
export class PrismaPhotoUploadRepository implements PhotoUploadRepositoryPort {
  constructor(private readonly prisma: PrismaClient) {}

  record(upload: NewPhotoUpload): Promise<PhotoUpload> {
    return this.prisma.photoUpload.create({ data: upload });
  }

  findByUrl(photoUrl: string): Promise<PhotoUpload | null> {
    return this.prisma.photoUpload.findUnique({ where: { photoUrl } });
  }

  countPendingSince(uploaderKey: string, since: Date): Promise<number> {
    return this.prisma.photoUpload.count({
      where: { uploaderKey, createdAt: { gte: since }, reportId: null },
    });
  }

  async claim(photoUrl: string, now: Date): Promise<PhotoUpload | null> {
    // UPDATE ... WHERE consumed_at IS NULL: Postgres bloquea la fila, así que de dos
    // peticiones simultáneas solo una modifica la fila (count = 1).
    const { count } = await this.prisma.photoUpload.updateMany({
      where: { photoUrl, consumedAt: null, expiresAt: { gt: now } },
      data: { consumedAt: now },
    });
    return count === 1 ? this.findByUrl(photoUrl) : null;
  }

  async release(photoUrl: string): Promise<void> {
    await this.prisma.photoUpload.updateMany({
      where: { photoUrl, reportId: null },
      data: { consumedAt: null },
    });
  }

  async attachReport(photoUrl: string, reportId: string): Promise<void> {
    await this.prisma.photoUpload.update({ where: { photoUrl }, data: { reportId } });
  }

  listExpiredPending(now: Date, limit: number): Promise<PhotoUpload[]> {
    return this.prisma.photoUpload.findMany({
      where: { consumedAt: null, reportId: null, expiresAt: { lte: now } },
      orderBy: { expiresAt: "asc" },
      take: limit,
    });
  }

  async deleteMany(ids: string[]): Promise<void> {
    if (ids.length === 0) return;
    await this.prisma.photoUpload.deleteMany({ where: { id: { in: ids } } });
  }

  async reassignUploader(fromUserId: string, toUserId: string): Promise<void> {
    await this.prisma.photoUpload.updateMany({
      where: { uploaderId: fromUserId },
      data: { uploaderId: toUserId },
    });
  }
}
