// Adaptadores en memoria para probar los casos de uso y la API sin base de datos ni red.
// Implementan los mismos puertos que los adaptadores reales (Prisma, Supabase, CLIP, Nominatim…).
import crypto from "crypto";
import type { AnimalDetectionPort, AnimalDetectionResult } from "../../application/ports/AnimalDetectionPort";
import type {
  DuplicateCandidate,
  DuplicateDetectionPort,
  DuplicateQuery,
} from "../../application/ports/DuplicateDetectionPort";
import type { GeocodingPort, ReverseGeocodeResult } from "../../application/ports/GeocodingPort";
import type {
  NewPhotoUpload,
  PhotoStoragePort,
  PhotoUpload,
  PhotoUploadRepositoryPort,
  StoredPhoto,
} from "../../application/ports/PhotoPorts";
import type {
  NewReport,
  ParentCaseUpdate,
  ReportRepositoryPort,
  ReportWithLastNote,
  RescuerReportFilter,
  StatusChange,
} from "../../application/ports/ReportRepositoryPort";
import type { AccessTokenVerifierPort, VerifiedIdentity } from "../../application/ports/SecurityPorts";
import type {
  ManagedAccount,
  UserChanges,
  UserRepositoryPort,
} from "../../application/ports/UserRepositoryPort";
import { NotFoundError } from "../../domain/errors";
import type { ImageType } from "../../domain/photo";
import type { Report, ReportNote } from "../../domain/report";
import { rankDuplicateCandidates, type DuplicateRules, type NearbyReport } from "../../domain/duplicates";
import { ACTIVE_STATUSES } from "../../domain/reportLifecycle";
import { VERIFIABLE_ROLES, type AccountStatus, type User } from "../../domain/user";

/**
 * Simula Supabase Auth: cada sesión emitida es un token opaco asociado a una identidad.
 * Los tokens que no emitió (o que se revocaron) no son válidos.
 */
export class FakeSupabaseAuth implements AccessTokenVerifierPort {
  private readonly sessions = new Map<string, VerifiedIdentity>();

  issue(identity: VerifiedIdentity): string {
    const token = `token-${crypto.randomUUID()}`;
    this.sessions.set(token, identity);
    return token;
  }

  revoke(token: string) {
    this.sessions.delete(token);
  }

  async verify(token: string) {
    return this.sessions.get(token) ?? null;
  }
}

/** Perfiles de `public.users`; `createFromAuth` imita el trigger on_auth_user_created_huellas. */
export class InMemoryUserRepository implements UserRepositoryPort {
  readonly users: User[] = [];

  add(data: Partial<User> & Pick<User, "role" | "status">): User {
    const user: User = {
      id: crypto.randomUUID(),
      email: null,
      name: "",
      phone: null,
      coverageZone: null,
      authProvider: "email",
      isAnonymous: false,
      emailConfirmedAt: new Date(),
      profileCompleted: true,
      createdAt: new Date(),
      ...data,
    };
    this.users.push(user);
    return user;
  }

  async findById(id: string) {
    return this.users.find((u) => u.id === id) ?? null;
  }

  async update(id: string, changes: UserChanges) {
    const user = await this.findById(id);
    if (!user) throw new NotFoundError("La cuenta no existe.");
    Object.assign(user, changes);
    return user;
  }

  async listVerifiable(status?: AccountStatus): Promise<ManagedAccount[]> {
    return this.users
      .filter((u) => VERIFIABLE_ROLES.includes(u.role) && (!status || u.status === status))
      .map((u) => ({ ...u, reportsCount: 0 }));
  }
}

export class InMemoryReportRepository implements ReportRepositoryPort {
  readonly reports: Report[] = [];
  readonly notes: ReportNote[] = [];

  async findById(id: string) {
    return this.reports.find((r) => r.id === id) ?? null;
  }

  async findByTrackingCode(trackingCode: string) {
    return this.reports.find((r) => r.trackingCode === trackingCode) ?? null;
  }

  async findByPhotoUrl(photoUrl: string) {
    return this.reports.find((r) => r.photoUrl === photoUrl) ?? null;
  }

  async trackingCodeExists(trackingCode: string) {
    return this.reports.some((r) => r.trackingCode === trackingCode);
  }

  async create(data: NewReport, parent?: ParentCaseUpdate) {
    if (this.reports.some((r) => r.photoUrl === data.photoUrl)) {
      throw new Error("unique constraint: reports_photo_url_key");
    }
    const now = new Date();
    const report: Report = {
      ...data,
      id: crypto.randomUUID(),
      discardReason: null,
      linkedReportsCount: 0,
      createdAt: now,
      updatedAt: now,
    };
    this.reports.push(report);
    if (parent) {
      const main = (await this.findById(parent.id))!;
      // Equivale al trigger refresh_linked_reports_count.
      main.linkedReportsCount = this.reports.filter((r) => r.parentReportId === main.id).length;
      main.severity = parent.severity;
      main.conditions = parent.conditions;
    }
    return report;
  }

  async listByUser(userId: string) {
    return this.reports.filter((r) => r.userId === userId);
  }

  async reassignOwner(fromUserId: string, toUserId: string) {
    const owned = this.reports.filter((r) => r.userId === fromUserId);
    for (const report of owned) report.userId = toUserId;
    return owned.length;
  }

  async listCases(filter: RescuerReportFilter): Promise<ReportWithLastNote[]> {
    return this.reports
      .filter((r) => r.parentReportId === null)
      .filter((r) => !filter.verificationStatus || r.verificationStatus === filter.verificationStatus)
      .filter((r) => !filter.statuses || filter.statuses.includes(r.status))
      .map((r) => ({
        ...r,
        lastNote: [...this.notes].reverse().find((n) => n.reportId === r.id) ?? null,
      }));
  }

  async listNotes(reportId: string) {
    return this.notes.filter((n) => n.reportId === reportId);
  }

  async changeStatus(change: StatusChange) {
    const report = await this.findById(change.reportId);
    if (!report) throw new NotFoundError("Reporte no encontrado.");
    report.status = change.status;
    if (change.verificationStatus) report.verificationStatus = change.verificationStatus;
    if (change.discardReason) report.discardReason = change.discardReason;
    report.updatedAt = new Date();
    this.notes.push({
      id: crypto.randomUUID(),
      reportId: report.id,
      authorId: change.authorId,
      status: change.status,
      note: change.note,
      createdAt: new Date(),
    });
    return report;
  }
}

/** Misma preselección que el adaptador PostGIS y la misma puntuación del dominio. */
export class InMemoryDuplicateDetection implements DuplicateDetectionPort {
  constructor(
    private readonly reports: InMemoryReportRepository,
    private readonly rules: DuplicateRules = {
      radiusMeters: 300,
      windowHours: 48,
      minTextSimilarity: 0.1,
      maxResults: 3,
    },
  ) {}

  async findCandidates(query: DuplicateQuery): Promise<DuplicateCandidate[]> {
    const nearby: NearbyReport[] = this.reports.reports
      .filter((r) => r.parentReportId === null && ACTIVE_STATUSES.includes(r.status))
      .filter((r) => r.verificationStatus !== "DESCARTADO")
      .filter((r) => r.latitude !== null && r.longitude !== null)
      .map((r) => ({ ...r, latitude: r.latitude!, longitude: r.longitude! }));
    return rankDuplicateCandidates(query, nearby, this.rules);
  }
}

export class InMemoryPhotoUploads implements PhotoUploadRepositoryPort {
  readonly uploads: PhotoUpload[] = [];

  async record(data: NewPhotoUpload) {
    const upload: PhotoUpload = {
      ...data,
      id: crypto.randomUUID(),
      createdAt: new Date(),
      consumedAt: null,
      reportId: null,
    };
    this.uploads.push(upload);
    return upload;
  }

  async findByUrl(photoUrl: string) {
    return this.uploads.find((u) => u.photoUrl === photoUrl) ?? null;
  }

  async countPendingSince(uploaderKey: string, since: Date) {
    return this.uploads.filter(
      (u) => u.uploaderKey === uploaderKey && u.createdAt >= since && u.reportId === null,
    ).length;
  }

  async claim(photoUrl: string, now: Date) {
    const upload = await this.findByUrl(photoUrl);
    if (!upload || upload.consumedAt || upload.expiresAt <= now) return null;
    upload.consumedAt = now;
    return upload;
  }

  async release(photoUrl: string) {
    const upload = await this.findByUrl(photoUrl);
    if (upload && !upload.reportId) upload.consumedAt = null;
  }

  async attachReport(photoUrl: string, reportId: string) {
    const upload = await this.findByUrl(photoUrl);
    if (upload) upload.reportId = reportId;
  }

  async listExpiredPending(now: Date, limit: number) {
    return this.uploads
      .filter((u) => u.consumedAt === null && u.reportId === null && u.expiresAt <= now)
      .slice(0, limit);
  }

  async deleteMany(ids: string[]) {
    for (let i = this.uploads.length - 1; i >= 0; i--) {
      if (ids.includes(this.uploads[i].id)) this.uploads.splice(i, 1);
    }
  }

  async reassignUploader(fromUserId: string, toUserId: string) {
    for (const upload of this.uploads) {
      if (upload.uploaderId === fromUserId) upload.uploaderId = toUserId;
    }
  }
}

/** La IA «no ve» un animal si el archivo contiene el texto NOANIMAL. */
export class FakeAnimalDetector implements AnimalDetectionPort {
  async detectAnimal(content: Buffer): Promise<AnimalDetectionResult> {
    return content.includes("NOANIMAL")
      ? { hasAnimal: false, confidence: 0.81, label: "objeto_o_paisaje" }
      : { hasAnimal: true, confidence: 0.93, label: "dog" };
  }
}

export class FakeGeocoding implements GeocodingPort {
  async reverseGeocode(): Promise<ReverseGeocodeResult> {
    return { sector: "Iñaquito, Quito", displayName: "Iñaquito, Quito, Ecuador" };
  }
}

export class InMemoryPhotoStorage implements PhotoStoragePort {
  readonly files = new Set<string>();
  private count = 0;

  async save(_content: Buffer, type: ImageType): Promise<StoredPhoto> {
    const path = `test/${++this.count}.${type}`;
    this.files.add(path);
    return { url: `https://storage.test/reportes/${path}`, path };
  }

  async remove(paths: string[]) {
    for (const path of paths) this.files.delete(path);
  }
}
