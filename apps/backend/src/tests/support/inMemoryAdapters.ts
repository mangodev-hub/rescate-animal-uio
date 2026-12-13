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
  OperationalMetrics,
  ParentCaseUpdate,
  ReportRepositoryPort,
  ReportWithLastNote,
  RescuerReportFilter,
  StatusChange,
} from "../../application/ports/ReportRepositoryPort";
import type {
  AccessTokenVerifierPort,
  AccountAdminPort,
  VerifiedIdentity,
} from "../../application/ports/SecurityPorts";
import type { SystemConfigPort } from "../../application/ports/SystemConfigPort";
import type {
  AccountListFilter,
  ManagedAccount,
  UserChanges,
  UserRepositoryPort,
} from "../../application/ports/UserRepositoryPort";
import { NotFoundError } from "../../domain/errors";
import type { ImageType } from "../../domain/photo";
import type { Report, ReportNote, Severity } from "../../domain/report";
import {
  rankDuplicateCandidates,
  type DuplicateRules,
  type NearbyReport,
} from "../../domain/duplicates";
import { ACTIVE_STATUSES } from "../../domain/reportLifecycle";
import {
  DEFAULT_SYSTEM_CONFIG,
  type SystemConfig,
  type SystemConfigPatch,
} from "../../domain/systemConfig";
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

  revokeAllForUser(userId: string) {
    for (const [token, identity] of this.sessions.entries()) {
      if (identity.sub === userId) this.sessions.delete(token);
    }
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
    return this.listAccounts({ status, includeAll: false });
  }

  async listAccounts(filter: AccountListFilter = {}): Promise<ManagedAccount[]> {
    return this.users
      .filter((u) => !u.isAnonymous)
      .filter((u) =>
        filter.role
          ? u.role === filter.role
          : filter.includeAll
            ? true
            : VERIFIABLE_ROLES.includes(u.role),
      )
      .filter((u) => !filter.status || u.status === filter.status)
      .map((u) => ({ ...u, reportsCount: 0 }));
  }

  remove(id: string): boolean {
    const index = this.users.findIndex((u) => u.id === id);
    if (index === -1) return false;
    this.users.splice(index, 1);
    return true;
  }
}

export class InMemoryReportRepository implements ReportRepositoryPort {
  readonly reports: Report[] = [];
  readonly notes: ReportNote[] = [];
  readonly dismissedPairs = new Set<string>();

  constructor(private readonly users?: InMemoryUserRepository) {}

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
      assignedToId: null,
      assignedAt: null,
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

  anonymizeOwner(userId: string) {
    for (const report of this.reports) {
      if (report.userId === userId) report.userId = null;
    }
  }

  async listCases(filter: RescuerReportFilter): Promise<ReportWithLastNote[]> {
    return this.reports
      .filter((r) => r.parentReportId === null)
      .filter((r) => !filter.verificationStatus || r.verificationStatus === filter.verificationStatus)
      .filter((r) => !filter.statuses || filter.statuses.includes(r.status))
      .filter((r) => !filter.assignedToId || r.assignedToId === filter.assignedToId)
      .map((r) => ({
        ...r,
        assignedToName:
          r.assignedToId && this.users
            ? (this.users.users.find((u) => u.id === r.assignedToId)?.name ?? null)
            : null,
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

  async assignCase(reportId: string, rescuerId: string) {
    const report = await this.findById(reportId);
    if (!report) throw new NotFoundError("Reporte no encontrado.");
    report.assignedToId = rescuerId;
    report.assignedAt = new Date();
    report.updatedAt = new Date();
    const assignee = this.users?.users.find((u) => u.id === rescuerId)?.name ?? null;
    return { ...report, assignedToName: assignee };
  }

  async addNote(input: {
    reportId: string;
    authorId: string;
    status: string;
    note: string;
  }): Promise<ReportNote> {
    const note: ReportNote = {
      id: crypto.randomUUID(),
      reportId: input.reportId,
      authorId: input.authorId,
      status: input.status,
      note: input.note,
      createdAt: new Date(),
    };
    this.notes.push(note);
    return note;
  }

  async mergeDuplicate(input: {
    duplicateId: string;
    targetId: string;
    severity: Severity | null;
    conditions: string[];
    authorId: string;
  }) {
    const target = await this.findById(input.targetId);
    const duplicate = await this.findById(input.duplicateId);
    if (!target || !duplicate) throw new NotFoundError("Reporte no encontrado.");
    for (const r of this.reports) {
      if (r.parentReportId === duplicate.id) r.parentReportId = target.id;
    }
    duplicate.parentReportId = target.id;
    target.severity = input.severity;
    target.conditions = input.conditions;
    target.linkedReportsCount = this.reports.filter((r) => r.parentReportId === target.id).length;
    target.updatedAt = new Date();
    this.notes.push({
      id: crypto.randomUUID(),
      reportId: target.id,
      authorId: input.authorId,
      status: target.status,
      note: "Caso consolidado: se unió un reporte duplicado desde el panel de rescate.",
      createdAt: new Date(),
    });
    return target;
  }

  async listDismissedDuplicatePairs() {
    return new Set(this.dismissedPairs);
  }

  async dismissDuplicatePair(reportAId: string, reportBId: string) {
    this.dismissedPairs.add(`${reportAId}::${reportBId}`);
  }

  async getOperationalMetrics(): Promise<OperationalMetrics> {
    const parents = this.reports.filter((r) => r.parentReportId === null);
    const resolvedCases = parents.filter((r) =>
      ["RESCATADO", "CERRADO", "RESUELTO"].includes(r.status),
    ).length;
    const detectedDuplicates = this.reports.filter((r) => r.parentReportId !== null).length;
    const openCriticalAlerts = parents.filter(
      (r) =>
        ACTIVE_STATUSES.includes(r.status) &&
        r.severity === "URGENTE" &&
        r.verificationStatus !== "DESCARTADO",
    ).length;

    const diffs: number[] = [];
    for (const p of parents) {
      const firstNote = this.notes.find((n) => n.reportId === p.id);
      if (firstNote) {
        diffs.push((firstNote.createdAt.getTime() - p.createdAt.getTime()) / 60_000);
      }
    }
    const zoneCounts = new Map<string, number>();
    for (const p of parents) {
      const key = p.sector?.trim() || "Sin sector";
      zoneCounts.set(key, (zoneCounts.get(key) ?? 0) + 1);
    }

    return {
      avgResponseMinutes:
        diffs.length > 0
          ? Math.round(diffs.reduce((sum, v) => sum + v, 0) / diffs.length)
          : null,
      resolvedCases,
      detectedDuplicates,
      openCriticalAlerts,
      totalCases: parents.length,
      topZones: [...zoneCounts.entries()]
        .map(([sector, count]) => ({ sector, count }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 5),
    };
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

  async findCandidates(
    query: DuplicateQuery,
    rulesOverride?: Partial<DuplicateRules>,
  ): Promise<DuplicateCandidate[]> {
    const effective = { ...this.rules, ...rulesOverride };
    const nearby: NearbyReport[] = this.reports.reports
      .filter((r) => r.parentReportId === null && ACTIVE_STATUSES.includes(r.status))
      .filter((r) => r.verificationStatus !== "DESCARTADO")
      .filter((r) => r.latitude !== null && r.longitude !== null)
      .map((r) => ({ ...r, latitude: r.latitude!, longitude: r.longitude! }));
    return rankDuplicateCandidates(query, nearby, effective);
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

/** Simula `supabase.auth.admin.deleteUser` y las cascadas/anonimización de Postgres. */
export class FakeAccountAdmin implements AccountAdminPort {
  constructor(
    private readonly users: InMemoryUserRepository,
    private readonly auth: FakeSupabaseAuth,
    private readonly reports: InMemoryReportRepository,
  ) {}

  async deleteUser(userId: string): Promise<void> {
    if (!this.users.remove(userId)) {
      throw new NotFoundError("La cuenta no existe.");
    }
    this.auth.revokeAllForUser(userId);
    this.reports.anonymizeOwner(userId);
  }
}

export class InMemorySystemConfig implements SystemConfigPort {
  config: SystemConfig = { ...DEFAULT_SYSTEM_CONFIG, updatedAt: new Date() };

  async get(): Promise<SystemConfig> {
    return { ...this.config };
  }

  async update(patch: SystemConfigPatch): Promise<SystemConfig> {
    this.config = { ...this.config, ...patch, updatedAt: new Date() };
    return { ...this.config };
  }
}
