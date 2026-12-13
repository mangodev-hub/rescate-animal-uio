import { ChangeAccountVerification } from "../../application/use-cases/admin/ChangeAccountVerification";
import { GetOperationalMetrics } from "../../application/use-cases/admin/GetOperationalMetrics";
import { GetSystemConfig } from "../../application/use-cases/admin/GetSystemConfig";
import { ListManagedAccounts } from "../../application/use-cases/admin/ListManagedAccounts";
import { UpdateAccountRole } from "../../application/use-cases/admin/UpdateAccountRole";
import { UpdateSystemConfig } from "../../application/use-cases/admin/UpdateSystemConfig";
import { CompleteProfile } from "../../application/use-cases/auth/CompleteProfile";
import { DeleteMyAccount } from "../../application/use-cases/auth/DeleteMyAccount";
import { GetCurrentProfile } from "../../application/use-cases/auth/GetCurrentProfile";
import { CheckDuplicates } from "../../application/use-cases/reports/CheckDuplicates";
import { ClaimAnonymousReports } from "../../application/use-cases/reports/ClaimAnonymousReports";
import { CleanupOrphanPhotos } from "../../application/use-cases/reports/CleanupOrphanPhotos";
import { CreateReport } from "../../application/use-cases/reports/CreateReport";
import { ListMyReports } from "../../application/use-cases/reports/ListMyReports";
import { ResolveSector } from "../../application/use-cases/reports/ResolveSector";
import { TrackReport } from "../../application/use-cases/reports/TrackReport";
import {
  UploadReportPhoto,
  type UploadPolicy,
} from "../../application/use-cases/reports/UploadReportPhoto";
import { AddCaseNote } from "../../application/use-cases/rescuer/AddCaseNote";
import { AssignCase } from "../../application/use-cases/rescuer/AssignCase";
import { DiscardReport } from "../../application/use-cases/rescuer/DiscardReport";
import { DismissDuplicatePair } from "../../application/use-cases/rescuer/DismissDuplicatePair";
import { ListDuplicatePairs } from "../../application/use-cases/rescuer/ListDuplicatePairs";
import { ListRescuerReports } from "../../application/use-cases/rescuer/ListRescuerReports";
import { MergeDuplicateReports } from "../../application/use-cases/rescuer/MergeDuplicateReports";
import { UpdateCaseStatus } from "../../application/use-cases/rescuer/UpdateCaseStatus";
import type { AccountStatus, Role, User } from "../../domain/user";
import { createApp } from "../../infrastructure/http/app";
import {
  FakeAccountAdmin,
  FakeAnimalDetector,
  FakeGeocoding,
  FakeSupabaseAuth,
  InMemoryDuplicateDetection,
  InMemoryPhotoStorage,
  InMemoryPhotoUploads,
  InMemoryReportRepository,
  InMemorySystemConfig,
  InMemoryUserRepository,
} from "./inMemoryAdapters";

export interface TestAppOptions {
  uploadPolicy?: UploadPolicy;
  /** Reloj controlable para probar expiraciones. */
  now?: () => Date;
}

/** Arma la API real (rutas, middlewares y casos de uso) sobre adaptadores en memoria. */
export function buildTestApp(options: TestAppOptions = {}) {
  const now = options.now ?? (() => new Date());
  const users = new InMemoryUserRepository();
  const reports = new InMemoryReportRepository(users);
  const uploads = new InMemoryPhotoUploads();
  const storage = new InMemoryPhotoStorage();
  const auth = new FakeSupabaseAuth();
  const geocoding = new FakeGeocoding();
  const accountAdmin = new FakeAccountAdmin(users, auth, reports);
  const systemConfig = new InMemorySystemConfig();

  const app = createApp({
    verifier: auth,
    users,
    isAllowedOrigin: () => true,
    rateLimit: false,
    useCases: {
      getCurrentProfile: new GetCurrentProfile(users),
      completeProfile: new CompleteProfile(users),
      deleteMyAccount: new DeleteMyAccount(users, accountAdmin),
      uploadReportPhoto: new UploadReportPhoto(
        new FakeAnimalDetector(),
        storage,
        uploads,
        options.uploadPolicy ?? { ttlMinutes: 120, maxPendingPerHour: 50 },
        now,
      ),
      resolveSector: new ResolveSector(geocoding),
      checkDuplicates: new CheckDuplicates(
        new InMemoryDuplicateDetection(reports),
        {
          radiusMeters: 300,
          windowHours: 48,
        },
        systemConfig,
      ),
      createReport: new CreateReport(reports, uploads, geocoding, undefined, now),
      trackReport: new TrackReport(reports),
      listMyReports: new ListMyReports(reports),
      claimAnonymousReports: new ClaimAnonymousReports(auth, reports, uploads),
      listRescuerReports: new ListRescuerReports(reports, systemConfig, () => now().getTime()),
      assignCase: new AssignCase(reports),
      addCaseNote: new AddCaseNote(reports),
      updateCaseStatus: new UpdateCaseStatus(reports),
      discardReport: new DiscardReport(reports),
      listDuplicatePairs: new ListDuplicatePairs(reports, systemConfig),
      mergeDuplicateReports: new MergeDuplicateReports(reports),
      dismissDuplicatePair: new DismissDuplicatePair(reports),
      listManagedAccounts: new ListManagedAccounts(users),
      changeAccountVerification: new ChangeAccountVerification(users),
      updateAccountRole: new UpdateAccountRole(users),
      getOperationalMetrics: new GetOperationalMetrics(reports),
      getSystemConfig: new GetSystemConfig(systemConfig),
      updateSystemConfig: new UpdateSystemConfig(systemConfig),
    },
  });

  /** Simula registrarse/iniciar sesión en Supabase: crea el perfil y emite un token. */
  const signIn = (
    role: Role,
    status: AccountStatus = "ACTIVO",
    extra: Partial<User> = {},
  ): { user: User; token: string } => {
    const email = `${role.toLowerCase()}-${Math.random().toString(36).slice(2)}@quito.ec`;
    const user = users.add({
      email,
      name: `Cuenta ${role}`,
      role,
      status,
      phone: "0991234567",
      coverageZone: "Norte",
      ...extra,
    });
    return { user, token: auth.issue({ sub: user.id, email: user.email, isAnonymous: user.isAnonymous }) };
  };

  /** Simula `supabase.auth.signInAnonymously()`. */
  const signInAnonymously = () => {
    const user = users.add({
      role: "CIUDADANO",
      status: "ACTIVO",
      isAnonymous: true,
      authProvider: "anonymous",
      emailConfirmedAt: null,
      profileCompleted: false,
    });
    return { user, token: auth.issue({ sub: user.id, email: null, isAnonymous: true }) };
  };

  const cleanup = new CleanupOrphanPhotos(uploads, storage, now);

  return {
    app,
    users,
    reports,
    uploads,
    storage,
    auth,
    systemConfig,
    signIn,
    signInAnonymously,
    cleanup,
  };
}

// Firmas mínimas de archivos para las subidas de prueba.
export const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.from("perro")]);
export const JPEG_NO_ANIMAL = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.from("NOANIMAL")]);
export const MP4 = Buffer.concat([Buffer.from([0, 0, 0, 0x18]), Buffer.from("ftypmp42")]);
