import type { ChangeAccountVerification } from "../../application/use-cases/admin/ChangeAccountVerification";
import type { ListManagedAccounts } from "../../application/use-cases/admin/ListManagedAccounts";
import type { CompleteProfile } from "../../application/use-cases/auth/CompleteProfile";
import type { GetCurrentProfile } from "../../application/use-cases/auth/GetCurrentProfile";
import type { CheckDuplicates } from "../../application/use-cases/reports/CheckDuplicates";
import type { ClaimAnonymousReports } from "../../application/use-cases/reports/ClaimAnonymousReports";
import type { CreateReport } from "../../application/use-cases/reports/CreateReport";
import type { ListMyReports } from "../../application/use-cases/reports/ListMyReports";
import type { ResolveSector } from "../../application/use-cases/reports/ResolveSector";
import type { TrackReport } from "../../application/use-cases/reports/TrackReport";
import type { UploadReportPhoto } from "../../application/use-cases/reports/UploadReportPhoto";
import type { DiscardReport } from "../../application/use-cases/rescuer/DiscardReport";
import type { ListRescuerReports } from "../../application/use-cases/rescuer/ListRescuerReports";
import type { UpdateCaseStatus } from "../../application/use-cases/rescuer/UpdateCaseStatus";

/** Casos de uso que la capa HTTP expone como endpoints. */
export interface UseCases {
  getCurrentProfile: GetCurrentProfile;
  completeProfile: CompleteProfile;
  uploadReportPhoto: UploadReportPhoto;
  resolveSector: ResolveSector;
  checkDuplicates: CheckDuplicates;
  createReport: CreateReport;
  trackReport: TrackReport;
  listMyReports: ListMyReports;
  claimAnonymousReports: ClaimAnonymousReports;
  listRescuerReports: ListRescuerReports;
  updateCaseStatus: UpdateCaseStatus;
  discardReport: DiscardReport;
  listManagedAccounts: ListManagedAccounts;
  changeAccountVerification: ChangeAccountVerification;
}
