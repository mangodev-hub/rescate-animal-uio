import 'dart:typed_data';

import 'package:huellas_uio/core/domain/report_enums.dart';
import 'package:huellas_uio/core/result/result.dart';
import 'package:huellas_uio/features/admin/domain/entities/managed_account.dart';
import 'package:huellas_uio/features/admin/domain/entities/operational_metrics.dart';
import 'package:huellas_uio/features/admin/domain/entities/system_config.dart';
import 'package:huellas_uio/features/admin/domain/repositories/admin_repository.dart';
import 'package:huellas_uio/features/auth/domain/entities/app_user.dart';
import 'package:huellas_uio/features/auth/domain/entities/auth_session.dart';
import 'package:huellas_uio/features/auth/domain/entities/auth_event.dart';
import 'package:huellas_uio/features/auth/domain/entities/registration_outcome.dart';
import 'package:huellas_uio/features/auth/domain/repositories/auth_repository.dart';
import 'package:huellas_uio/features/cases/domain/entities/case_report.dart';
import 'package:huellas_uio/features/cases/domain/entities/duplicate_pair.dart';
import 'package:huellas_uio/features/cases/domain/repositories/cases_repository.dart';
import 'package:huellas_uio/features/report/domain/entities/entities.dart';
import 'package:huellas_uio/features/report/domain/repositories/report_repository.dart';

final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0]);

PhotoAnalysis samplePhoto({bool animal = true}) => PhotoAnalysis(
  photoUrl: '/uploads/x.jpg',
  isAnimalDetected: animal,
  confidence: 0.9,
  detectedLabel: animal ? 'dog' : 'objeto_o_paisaje',
  bytes: jpegBytes,
);

const sampleUser = AppUser(
  id: 'u1',
  name: 'Carlos Puente',
  email: 'carlos@quito.ec',
  role: UserRole.ciudadano,
  status: AccountStatus.activo,
);

/// Repositorio en memoria que registra las llamadas recibidas.
class FakeReportRepository implements ReportRepository {
  int analyzeCalls = 0;
  ReportDraft? submitted;
  String? lastDescription;

  @override
  Future<Result<PhotoAnalysis>> analyzePhoto(
    Uint8List bytes,
    String mimeType,
  ) async {
    analyzeCalls++;
    return Ok(samplePhoto());
  }

  @override
  Future<Result<List<DuplicateCandidate>>> findDuplicates(
    GeoPoint point,
    String? description,
  ) async {
    lastDescription = description;
    return const Ok([]);
  }

  @override
  Future<Result<CreatedReport>> submit(ReportDraft draft) async {
    submitted = draft;
    return const Ok(CreatedReport(trackingCode: 'ABCD234567', message: 'ok'));
  }
}

class FakeAuthRepository implements AuthRepository {
  int registerCalls = 0;
  int socialCalls = 0;
  UserRole? lastSocialRole;
  String? lastNewPassword;
  String? lastUpdatedEmail;
  String? lastResentTo;
  int deleteAccountCalls = 0;

  /// Simula que Supabase exige confirmar el correo (sin sesión al registrarse).
  bool requireEmailConfirmation = false;

  @override
  Future<Result<RegistrationOutcome>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? phone,
    String? coverageZone,
  }) async {
    registerCalls++;
    return Ok(
      requireEmailConfirmation
          ? const RegistrationOutcome(message: 'Revisa tu correo')
          : const RegistrationOutcome(
              message: 'ok',
              session: AuthSession(token: 'jwt', user: sampleUser),
            ),
    );
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async => const Ok(AuthSession(token: 'jwt', user: sampleUser));

  @override
  Future<Result<void>> startSocialLogin({
    required SocialProvider provider,
    required UserRole role,
    String? phone,
    String? coverageZone,
  }) async {
    socialCalls++;
    lastSocialRole = role;
    return const Ok(null);
  }

  @override
  Future<Result<String>> resendConfirmationEmail(String email) async {
    lastResentTo = email;
    return const Ok('reenviado');
  }

  @override
  Future<Result<String>> requestPasswordReset(String email) async =>
      const Ok('enviado');

  @override
  Future<Result<String>> updatePassword(String password) async {
    lastNewPassword = password;
    return const Ok('actualizada');
  }

  @override
  Future<Result<String>> updateEmail(String email) async {
    lastUpdatedEmail = email;
    return const Ok('correo actualizado');
  }

  @override
  Future<Result<String>> deleteAccount() async {
    deleteAccountCalls++;
    return const Ok('cuenta eliminada');
  }

  @override
  Future<Result<AuthSession?>> restoreSession() async => const Ok(null);

  @override
  Future<Result<void>> logout() async => const Ok(null);

  @override
  Future<Result<AuthSession>> refreshSession() async =>
      const Ok(AuthSession(token: 'jwt-nuevo', user: sampleUser));

  @override
  Stream<AuthEvent> authEvents() => const Stream.empty();
}

/// Repositorio de administración que registra el último cambio de estado y rol.
class FakeAdminRepository implements AdminRepository {
  AccountStatus? lastStatus;
  UserRole? lastRole;
  SystemConfig? lastConfig;

  @override
  Future<Result<List<ManagedAccount>>> getAccounts(
    AccountFilter filter,
  ) async => const Ok([]);

  @override
  Future<Result<String>> setAccountStatus(
    String accountId,
    AccountStatus status,
  ) async {
    lastStatus = status;
    return const Ok('ok');
  }

  @override
  Future<Result<String>> updateAccountRole(
    String accountId,
    UserRole role,
  ) async {
    lastRole = role;
    return const Ok('rol actualizado');
  }

  @override
  Future<Result<OperationalMetrics>> getOperationalMetrics() async => const Ok(
    OperationalMetrics(
      avgResponseMinutes: 25,
      resolvedCases: 3,
      detectedDuplicates: 1,
      openCriticalAlerts: 2,
      totalCases: 6,
      topZones: [ZoneIncidence(sector: 'Iñaquito', count: 4)],
    ),
  );

  @override
  Future<Result<SystemConfig>> getSystemConfig() async => const Ok(
    SystemConfig(
      duplicateRadiusMeters: 300,
      duplicateWindowMinutes: 2880,
      duplicateMinTextSimilarity: 0.1,
      weightSeverity: 0.55,
      weightAge: 0.25,
      weightDistance: 0.2,
    ),
  );

  @override
  Future<Result<SystemConfig>> updateSystemConfig(SystemConfig config) async {
    lastConfig = config;
    return Ok(config);
  }
}

ManagedAccount sampleAccount({
  UserRole role = UserRole.rescatista,
  AccountStatus status = AccountStatus.pendienteVerificacion,
}) => ManagedAccount(
  id: 'a1',
  name: 'Ana Rescate',
  email: 'ana@quito.ec',
  role: role,
  status: status,
  createdAt: DateTime(2026, 11, 9),
  reportsCount: 0,
  phone: '0991234567',
  coverageZone: 'Norte',
);

class FakeCasesRepository implements CasesRepository {
  CaseStep? lastStatus;
  String? lastNote;
  String? lastAssignedId;
  String? lastAddedNote;
  String? lastMergedDuplicateId;

  @override
  Future<Result<String>> updateCaseStatus(
    String id,
    CaseStep status,
    String? note,
  ) async {
    lastStatus = status;
    lastNote = note;
    return const Ok('Estado del caso actualizado.');
  }

  @override
  Future<Result<String>> assignCase(String id) async {
    lastAssignedId = id;
    return const Ok('Caso asignado.');
  }

  @override
  Future<Result<String>> addCaseNote(String id, String note) async {
    lastAddedNote = note;
    return const Ok('Nota guardada.');
  }

  @override
  Future<Result<String>> discardReport(String id, String reason) async =>
      Ok(reason);

  @override
  Future<Result<List<CaseReport>>> getMyReports() async => const Ok([]);

  @override
  Future<Result<List<CaseReport>>> getRescuerReports(
    RescuerFilter filter, {
    double? lat,
    double? lng,
  }) async => const Ok([]);

  @override
  Future<Result<List<DuplicatePair>>> getDuplicatePairs() async => const Ok([]);

  @override
  Future<Result<String>> mergeDuplicateReports({
    required String duplicateId,
    required String targetId,
  }) async {
    lastMergedDuplicateId = duplicateId;
    return const Ok('Reportes unidos.');
  }

  @override
  Future<Result<String>> dismissDuplicatePair(
    String reportAId,
    String reportBId,
  ) async => const Ok('Sugerencia descartada.');
}
