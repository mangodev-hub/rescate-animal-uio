import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/domain/report_enums.dart';
import 'package:huellas_uio/core/error/exceptions.dart';
import 'package:huellas_uio/core/error/failures.dart';
import 'package:huellas_uio/core/result/result.dart';
import 'package:huellas_uio/features/auth/domain/entities/app_user.dart';
import 'package:huellas_uio/features/auth/domain/entities/auth_session.dart';
import 'package:huellas_uio/features/auth/domain/usecases/delete_account.dart';
import 'package:huellas_uio/features/auth/domain/usecases/login_user.dart';
import 'package:huellas_uio/features/auth/domain/usecases/logout_user.dart';
import 'package:huellas_uio/features/auth/domain/usecases/refresh_session.dart';
import 'package:huellas_uio/features/auth/domain/usecases/register_user.dart';
import 'package:huellas_uio/features/auth/domain/usecases/request_password_reset.dart';
import 'package:huellas_uio/features/auth/domain/usecases/resend_confirmation_email.dart';
import 'package:huellas_uio/features/auth/domain/usecases/reset_password.dart';
import 'package:huellas_uio/features/auth/domain/usecases/restore_session.dart';
import 'package:huellas_uio/features/auth/domain/usecases/social_login.dart';
import 'package:huellas_uio/features/auth/domain/usecases/update_email.dart';
import 'package:huellas_uio/features/auth/domain/usecases/watch_auth_events.dart';
import 'package:huellas_uio/features/auth/presentation/controllers/session_controller.dart';
import 'package:huellas_uio/features/cases/domain/usecases/add_case_note.dart';
import 'package:huellas_uio/features/cases/domain/usecases/assign_case.dart';
import 'package:huellas_uio/features/cases/domain/usecases/merge_duplicate_reports.dart';
import 'package:huellas_uio/features/cases/domain/usecases/update_case_status.dart';
import 'package:huellas_uio/features/tracking/data/models/tracking_info_model.dart';
import 'package:huellas_uio/features/tracking/domain/usecases/get_case_status.dart';

import '../helpers/fakes.dart';

void main() {
  group('RF01 · RegisterUser', () {
    test(
      'rescatista sin teléfono ni zona es rechazado sin llamar al servidor',
      () async {
        final repo = FakeAuthRepository();
        final result = await RegisterUser(repo)(
          const RegisterParams(
            name: 'Ana Rescate',
            email: 'ana@quito.ec',
            password: '123456',
            role: UserRole.rescatista,
          ),
        );
        expect(result.failureOrNull, isA<ValidationFailure>());
        expect(repo.registerCalls, 0);
      },
    );

    test('ciudadano válido se registra', () async {
      final repo = FakeAuthRepository();
      final result = await RegisterUser(repo)(
        const RegisterParams(
          name: 'Carlos',
          email: 'c@quito.ec',
          password: '12345678',
          role: UserRole.ciudadano,
        ),
      );
      expect(result.isOk, isTrue);
      expect(repo.registerCalls, 1);
    });
  });

  group('RF01 · SocialLogin', () {
    test('abre el proveedor con el rol elegido', () async {
      final repo = FakeAuthRepository();
      final result = await SocialLogin(repo)(
        const SocialLoginParams(
          provider: SocialProvider.google,
          role: UserRole.ciudadano,
        ),
      );
      expect(result.isOk, isTrue);
      expect(repo.socialCalls, 1);
      expect(repo.lastSocialRole, UserRole.ciudadano);
    });

    test('rescatista sin teléfono ni zona no abre el proveedor', () async {
      final repo = FakeAuthRepository();
      final result = await SocialLogin(repo)(
        const SocialLoginParams(
          provider: SocialProvider.facebook,
          role: UserRole.rescatista,
        ),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repo.socialCalls, 0);
    });

    test('nadie se registra como administrador', () async {
      final repo = FakeAuthRepository();
      final result = await SocialLogin(repo)(
        const SocialLoginParams(
          provider: SocialProvider.google,
          role: UserRole.admin,
        ),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repo.socialCalls, 0);
    });

    test(
      'expone authError si falla restaurar sesión tras volver de OAuth',
      () async {
        final repo = _FailingRestoreAuthRepository();
        final controller = SessionController(
          loginUser: LoginUser(repo),
          registerUser: RegisterUser(repo),
          socialLogin: SocialLogin(repo),
          requestPasswordReset: RequestPasswordReset(repo),
          resendConfirmationEmail: ResendConfirmationEmail(repo),
          restoreSession: RestoreSession(repo),
          logoutUser: LogoutUser(repo),
          refreshSession: RefreshSession(repo),
          resetPassword: ResetPassword(repo),
          updateEmail: UpdateEmail(repo),
          deleteAccount: DeleteAccount(repo),
          watchAuthEvents: WatchAuthEvents(repo),
        );

        await controller.restore();

        expect(controller.isLoggedIn, isFalse);
        expect(controller.authError, contains('No hay conexión'));
      },
    );
  });

  group('RF01 · Verificación de correo', () {
    test('el registro sin sesión indica confirmar el correo', () async {
      final repo = FakeAuthRepository()..requireEmailConfirmation = true;
      final result = await RegisterUser(repo)(
        const RegisterParams(
          name: 'Carlos',
          email: 'c@quito.ec',
          password: '12345678',
          role: UserRole.ciudadano,
        ),
      );
      expect(result.valueOrNull?.needsEmailConfirmation, isTrue);
    });

    test('reenviar confirmación valida el correo', () async {
      final repo = FakeAuthRepository();
      final invalid = await ResendConfirmationEmail(repo)('no-es-correo');
      expect(invalid.failureOrNull, isA<ValidationFailure>());
      expect(repo.lastResentTo, isNull);
      final ok = await ResendConfirmationEmail(repo)(' c@quito.ec ');
      expect(ok.isOk, isTrue);
      expect(repo.lastResentTo, 'c@quito.ec');
    });

    test('correo sin confirmar y credenciales inválidas se distinguen', () {
      expect(
        mapExceptionToFailure(
          const AuthServiceException(
            'x',
            kind: AuthErrorKind.emailNotConfirmed,
          ),
        ),
        isA<EmailNotConfirmedFailure>(),
      );
      expect(
        mapExceptionToFailure(
          const AuthServiceException(
            'x',
            kind: AuthErrorKind.invalidCredentials,
          ),
        ),
        isA<UnauthorizedFailure>(),
      );
    });
  });

  group('RF01 · ResetPassword', () {
    test('exige 8 caracteres y que coincidan', () async {
      final repo = FakeAuthRepository();
      final short = await ResetPassword(repo)(
        const ResetPasswordParams(password: '1234', confirmation: '1234'),
      );
      final mismatch = await ResetPassword(repo)(
        const ResetPasswordParams(
          password: '12345678',
          confirmation: '87654321',
        ),
      );
      expect(short.failureOrNull, isA<ValidationFailure>());
      expect(mismatch.failureOrNull, isA<ValidationFailure>());
      expect(repo.lastNewPassword, isNull);
    });

    test('guarda la nueva contraseña con la sesión del enlace', () async {
      final repo = FakeAuthRepository();
      final result = await ResetPassword(repo)(
        const ResetPasswordParams(
          password: '12345678',
          confirmation: '12345678',
        ),
      );
      expect(result.isOk, isTrue);
      expect(repo.lastNewPassword, '12345678');
    });
  });

  group('RF01 · Gestión de cuenta (correo y baja)', () {
    test('UpdateEmail rechaza correo inválido o igual al actual sin llamar al servidor', () async {
      final repo = FakeAuthRepository();
      final badFormat = await UpdateEmail(repo)(
        const UpdateEmailParams(
          email: 'correo-mal',
          currentEmail: 'carlos@quito.ec',
        ),
      );
      final sameEmail = await UpdateEmail(repo)(
        const UpdateEmailParams(
          email: ' CARLOS@QUITO.EC ',
          currentEmail: 'carlos@quito.ec',
        ),
      );
      expect(badFormat.failureOrNull, isA<ValidationFailure>());
      expect(sameEmail.failureOrNull, isA<ValidationFailure>());
      expect(repo.lastUpdatedEmail, isNull);
    });

    test(
      'UpdateEmail normaliza y solicita cambio cuando el correo es nuevo',
      () async {
        final repo = FakeAuthRepository();
        final result = await UpdateEmail(repo)(
          const UpdateEmailParams(
            email: '  Nuevo@Quito.EC ',
            currentEmail: 'carlos@quito.ec',
          ),
        );
        expect(result.isOk, isTrue);
        expect(repo.lastUpdatedEmail, 'nuevo@quito.ec');
      },
    );

    test(
      'DeleteAccount llama al repositorio y limpia la sesión activa',
      () async {
        final repo = _ActiveSessionAuthRepository();
        final controller = SessionController(
          loginUser: LoginUser(repo),
          registerUser: RegisterUser(repo),
          socialLogin: SocialLogin(repo),
          requestPasswordReset: RequestPasswordReset(repo),
          resendConfirmationEmail: ResendConfirmationEmail(repo),
          restoreSession: RestoreSession(repo),
          logoutUser: LogoutUser(repo),
          refreshSession: RefreshSession(repo),
          resetPassword: ResetPassword(repo),
          updateEmail: UpdateEmail(repo),
          deleteAccount: DeleteAccount(repo),
          watchAuthEvents: WatchAuthEvents(repo),
        );

        await controller.restore();
        expect(controller.isLoggedIn, isTrue);

        final deleted = await controller.deleteAccount();
        expect(deleted.isOk, isTrue);
        expect(repo.deleteAccountCalls, 1);
        expect(controller.isLoggedIn, isFalse);
      },
    );
  });

  group('Errores de datos → fallos de dominio', () {
    test(
      '403 es ForbiddenFailure (rescatista pendiente) y 404 es NotFoundFailure',
      () {
        expect(
          mapExceptionToFailure(const ServerException('x', statusCode: 403)),
          isA<ForbiddenFailure>(),
        );
        expect(
          mapExceptionToFailure(const ServerException('x', statusCode: 404)),
          isA<NotFoundFailure>(),
        );
        expect(
          mapExceptionToFailure(const ServerException('x', statusCode: 401)),
          isA<UnauthorizedFailure>(),
        );
        expect(
          mapExceptionToFailure(const NetworkException('x')),
          isA<NetworkFailure>(),
        );
      },
    );
  });

  group('RF08 · GetCaseStatus', () {
    test('normaliza y valida el código', () {
      expect(GetCaseStatus.normalize(' m38g-bqv7w4 '), 'M38GBQV7W4');
      expect(GetCaseStatus.validate('M38GBQV7W4'), isNull);
      expect(GetCaseStatus.validate('ABC'), isNotNull);
    });

    test('interpreta la respuesta pública del backend', () {
      final info = TrackingInfoModel.fromJson({
        'trackingCode': 'JDDFQWQP4Y',
        'title': 'perro cafe',
        'photoUrl': '/uploads/x.png',
        'severity': 'URGENTE',
        'conditions': ['HERIDO', 'ATRAPADO', 'DESCONOCIDA'],
        'createdAt': '2026-11-09T18:09:54.065Z',
        'status': 'EN_RUTA',
        'currentStep': 'EN_RUTA',
        'timeline': [
          {
            'step': 'REPORTADO',
            'reached': true,
            'current': false,
            'at': '2026-11-09T18:09:39.559Z',
          },
          {
            'step': 'EN_RUTA',
            'reached': true,
            'current': true,
            'at': '2026-11-09T18:09:55.087Z',
          },
          {'step': 'RESCATADO', 'reached': false, 'current': false, 'at': null},
          {'step': 'CERRADO', 'reached': false, 'current': false, 'at': null},
        ],
        'lastNote': {
          'status': 'EN_RUTA',
          'note': 'Voy en camino',
          'createdAt': '2026-11-09T18:09:55.087Z',
        },
        'verificationStatus': 'POR_VERIFICAR',
        'location': {
          'latitude': -0.2,
          'longitude': -78.49,
          'sector': 'La Colón, Quito',
        },
        'linkedToCase': 'M38GBQV7W4',
        'linkedReportsCount': 1,
      });

      expect(info.severity, Severity.urgente);
      expect(info.conditions, [
        AnimalCondition.herido,
        AnimalCondition.atrapado,
      ]);
      expect(info.currentStep, CaseStep.enRuta);
      expect(info.timeline.where((t) => t.reached).length, 2);
      expect(info.lastNote?.note, 'Voy en camino');
      expect(info.hasLocation, isTrue);
    });
  });

  group('RF08 · UpdateCaseStatus', () {
    test('no permite volver a «Reportado»', () async {
      final repo = FakeCasesRepository();
      final result = await UpdateCaseStatus(repo)(
        const UpdateCaseStatusParams(
          reportId: 'r1',
          status: CaseStep.reportado,
        ),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repo.lastStatus, isNull);
    });

    test('el caso solo avanza y no se reabre (misma regla que el backend)', () {
      expect(nextCaseSteps('REPORTADO'), [
        CaseStep.enRuta,
        CaseStep.rescatado,
        CaseStep.cerrado,
      ]);
      expect(nextCaseSteps('RESCATADO'), [CaseStep.cerrado]);
      expect(nextCaseSteps('CERRADO'), isEmpty);
      expect(nextCaseSteps('DESCARTADO'), isEmpty);
    });

    test('rechaza retroceder sin llamar al servidor', () async {
      final repo = FakeCasesRepository();
      final result = await UpdateCaseStatus(repo)(
        const UpdateCaseStatusParams(
          reportId: 'r1',
          status: CaseStep.enRuta,
          currentStatus: 'RESCATADO',
        ),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(repo.lastStatus, isNull);
    });

    test('envía el nuevo estado con la nota limpia', () async {
      final repo = FakeCasesRepository();
      await UpdateCaseStatus(repo)(
        const UpdateCaseStatusParams(
          reportId: 'r1',
          status: CaseStep.enRuta,
          note: '  Voy en camino  ',
        ),
      );
      expect(repo.lastStatus, CaseStep.enRuta);
      expect(repo.lastNote, 'Voy en camino');
    });
  });

  group('HU10/HU11 · Asignación, Bitácora y Unión de Duplicados', () {
    test('AddCaseNote valida longitud mínima y guarda nota limpia', () async {
      final repo = FakeCasesRepository();
      final invalid = await AddCaseNote(repo)(
        const AddCaseNoteParams(reportId: 'r1', note: 'ok'),
      );
      expect(invalid.failureOrNull, isA<ValidationFailure>());

      final valid = await AddCaseNote(repo)(
        const AddCaseNoteParams(reportId: 'r1', note: '  En camino  '),
      );
      expect(valid.isOk, isTrue);
      expect(repo.lastAddedNote, 'En camino');
    });

    test('AssignCase y MergeDuplicateReports delegan correctamente', () async {
      final repo = FakeCasesRepository();
      expect((await AssignCase(repo)('r1')).isOk, isTrue);
      expect(repo.lastAssignedId, 'r1');

      final same = await MergeDuplicateReports(repo)(
        const MergeDuplicateParams(duplicateId: 'r1', targetId: 'r1'),
      );
      expect(same.failureOrNull, isA<ValidationFailure>());

      final merged = await MergeDuplicateReports(repo)(
        const MergeDuplicateParams(duplicateId: 'r2', targetId: 'r1'),
      );
      expect(merged.isOk, isTrue);
      expect(repo.lastMergedDuplicateId, 'r2');
    });
  });
}

class _FailingRestoreAuthRepository extends FakeAuthRepository {
  @override
  Future<Result<AuthSession?>> restoreSession() async =>
      const Err(NetworkFailure('No hay conexión con el servidor.'));
}

class _ActiveSessionAuthRepository extends FakeAuthRepository {
  @override
  Future<Result<AuthSession?>> restoreSession() async =>
      const Ok(AuthSession(token: 'jwt', user: sampleUser));
}
