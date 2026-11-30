import path from "path";
import { PrismaClient } from "@prisma/client";
import { createClient } from "@supabase/supabase-js";
import type { PhotoStoragePort } from "../application/ports/PhotoPorts";
import { ChangeAccountVerification } from "../application/use-cases/admin/ChangeAccountVerification";
import { ListManagedAccounts } from "../application/use-cases/admin/ListManagedAccounts";
import { CompleteProfile } from "../application/use-cases/auth/CompleteProfile";
import { GetCurrentProfile } from "../application/use-cases/auth/GetCurrentProfile";
import { CheckDuplicates } from "../application/use-cases/reports/CheckDuplicates";
import { ClaimAnonymousReports } from "../application/use-cases/reports/ClaimAnonymousReports";
import { CleanupOrphanPhotos } from "../application/use-cases/reports/CleanupOrphanPhotos";
import { CreateReport } from "../application/use-cases/reports/CreateReport";
import { ListMyReports } from "../application/use-cases/reports/ListMyReports";
import { ResolveSector } from "../application/use-cases/reports/ResolveSector";
import { TrackReport } from "../application/use-cases/reports/TrackReport";
import { UploadReportPhoto } from "../application/use-cases/reports/UploadReportPhoto";
import { DiscardReport } from "../application/use-cases/rescuer/DiscardReport";
import { ListRescuerReports } from "../application/use-cases/rescuer/ListRescuerReports";
import { UpdateCaseStatus } from "../application/use-cases/rescuer/UpdateCaseStatus";
import { NominatimGeocodingAdapter } from "./adapters/NominatimGeocodingAdapter";
import { LocalPhotoStorage, SupabasePhotoStorage } from "./adapters/PhotoAdapters";
import { PrismaDuplicateDetectionAdapter } from "./adapters/PrismaDuplicateDetectionAdapter";
import { PrismaPhotoUploadRepository } from "./adapters/PrismaPhotoUploadRepository";
import { PrismaReportRepository } from "./adapters/PrismaReportRepository";
import { PrismaUserRepository } from "./adapters/PrismaUserRepository";
import { SmartVisionAdapter } from "./adapters/SmartVisionAdapter";
import { SupabaseJwtVerifier } from "./adapters/SupabaseJwtVerifier";
import { config } from "./config";
import type { UseCases } from "./http/useCases";

/**
 * Raíz de composición: el único lugar que conoce las implementaciones concretas
 * (Prisma/Supabase Postgres, Supabase Auth y Storage, CLIP, Nominatim…) y las conecta
 * a los casos de uso.
 */
export function buildContainer() {
  const prisma = new PrismaClient();

  // Adaptadores de salida
  const users = new PrismaUserRepository(prisma);
  const reports = new PrismaReportRepository(prisma);
  const uploads = new PrismaPhotoUploadRepository(prisma);
  const verifier = new SupabaseJwtVerifier(config.supabase.url);
  const detector = new SmartVisionAdapter();
  const geocoding = new NominatimGeocodingAdapter();
  const duplicates = new PrismaDuplicateDetectionAdapter(prisma, config.duplicates);

  // Fotos: Supabase Storage con la secret key; sin ella, carpeta local (solo desarrollo).
  let photos: PhotoStoragePort;
  let uploadsDir: string | undefined;
  if (config.supabase.secretKey) {
    const supabase = createClient(config.supabase.url, config.supabase.secretKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    photos = new SupabasePhotoStorage(supabase, config.supabase.bucket);
  } else {
    if (config.isProduction) {
      throw new Error("Falta SUPABASE_SECRET_KEY: en producción las fotos deben ir a Supabase Storage.");
    }
    uploadsDir = path.join(process.cwd(), "uploads");
    photos = new LocalPhotoStorage(uploadsDir);
  }

  const useCases: UseCases = {
    getCurrentProfile: new GetCurrentProfile(users),
    completeProfile: new CompleteProfile(users),
    uploadReportPhoto: new UploadReportPhoto(detector, photos, uploads, config.uploads),
    resolveSector: new ResolveSector(geocoding),
    checkDuplicates: new CheckDuplicates(duplicates, {
      radiusMeters: config.duplicates.radiusMeters,
      windowHours: config.duplicates.windowHours,
    }),
    createReport: new CreateReport(reports, uploads, geocoding),
    trackReport: new TrackReport(reports),
    listMyReports: new ListMyReports(reports),
    claimAnonymousReports: new ClaimAnonymousReports(verifier, reports, uploads),
    listRescuerReports: new ListRescuerReports(reports),
    updateCaseStatus: new UpdateCaseStatus(reports),
    discardReport: new DiscardReport(reports),
    listManagedAccounts: new ListManagedAccounts(users),
    changeAccountVerification: new ChangeAccountVerification(users),
  };

  const cleanupOrphanPhotos = new CleanupOrphanPhotos(uploads, photos);

  return { prisma, useCases, verifier, users, uploadsDir, cleanupOrphanPhotos };
}
