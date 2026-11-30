import 'dart:typed_data';

import 'package:huellas_uio/core/domain/report_enums.dart';
import 'package:huellas_uio/core/result/result.dart';
import 'package:huellas_uio/features/admin/domain/entities/managed_account.dart';
import 'package:huellas_uio/features/admin/domain/repositories/admin_repository.dart';
import 'package:huellas_uio/features/auth/domain/entities/app_user.dart';
import 'package:huellas_uio/features/auth/domain/entities/auth_session.dart';
import 'package:huellas_uio/features/auth/domain/entities/auth_event.dart';
import 'package:huellas_uio/features/auth/domain/entities/registration_outcome.dart';
import 'package:huellas_uio/features/auth/domain/repositories/auth_repository.dart';
import 'package:huellas_uio/features/cases/domain/entities/case_report.dart';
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
  String? lastResentTo;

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
  Future<Result<AuthSession?>> restoreSession() async => const Ok(null);

  @override
  Future<Result<void>> logout() async => const Ok(null);

  @override
  Future<Result<AuthSession>> refreshSession() async =>
      const Ok(AuthSession(token: 'jwt-nuevo', user: sampleUser));

  @override
  Stream<AuthEvent> authEvents() => const Stream.empty();
}

/// Repositorio de administración que registra el último cambio de estado.
class FakeAdminRepository implements AdminRepository {
  AccountStatus? lastStatus;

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
  Future<Result<String>> discardReport(String id, String reason) async =>
      Ok(reason);

  @override
  Future<Result<List<CaseReport>>> getMyReports() async => const Ok([]);

  @override
  Future<Result<List<CaseReport>>> getRescuerReports(
    RescuerFilter filter,
  ) async => const Ok([]);
}
