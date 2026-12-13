import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/error/failures.dart';
import 'package:huellas_uio/features/admin/domain/entities/system_config.dart';
import 'package:huellas_uio/features/admin/domain/usecases/revoke_verification.dart';
import 'package:huellas_uio/features/admin/domain/usecases/update_account_role.dart';
import 'package:huellas_uio/features/admin/domain/usecases/update_system_config.dart';
import 'package:huellas_uio/features/admin/domain/usecases/verify_account.dart';
import 'package:huellas_uio/features/auth/domain/entities/app_user.dart';

import '../helpers/fakes.dart';

void main() {
  group('RF01 · VerifyAccount (administrador)', () {
    test('verifica a un rescatista pendiente (PENDIENTE → ACTIVO)', () async {
      final repo = FakeAdminRepository();
      final result = await VerifyAccount(repo)(sampleAccount());
      expect(result.isOk, isTrue);
      expect(repo.lastStatus, AccountStatus.activo);
    });

    test(
      'no verifica cuentas ya activas ni roles que no lo requieren',
      () async {
        final repo = FakeAdminRepository();
        final yaActiva = await VerifyAccount(repo)(
          sampleAccount(status: AccountStatus.activo),
        );
        final ciudadano = await VerifyAccount(repo)(
          sampleAccount(role: UserRole.ciudadano),
        );
        expect(yaActiva.failureOrNull, isA<ValidationFailure>());
        expect(ciudadano.failureOrNull, isA<ValidationFailure>());
        expect(repo.lastStatus, isNull);
      },
    );
  });

  group('RF01 · RevokeVerification', () {
    test('retira la verificación de una cuenta activa', () async {
      final repo = FakeAdminRepository();
      await RevokeVerification(repo)(
        sampleAccount(status: AccountStatus.activo),
      );
      expect(repo.lastStatus, AccountStatus.pendienteVerificacion);
    });

    test('rechaza una cuenta que ya está pendiente', () async {
      final repo = FakeAdminRepository();
      final result = await RevokeVerification(repo)(sampleAccount());
      expect(result.failureOrNull, isA<ValidationFailure>());
    });
  });

  group('HU12/HU13 · UpdateSystemConfig y UpdateAccountRole', () {
    test('rechaza radio fuera de rango o pesos todos en cero', () async {
      final repo = FakeAdminRepository();
      final badRadius = await UpdateSystemConfig(repo)(
        const SystemConfig(
          duplicateRadiusMeters: 5,
          duplicateWindowMinutes: 120,
          duplicateMinTextSimilarity: 0.1,
          weightSeverity: 0.5,
          weightAge: 0.3,
          weightDistance: 0.2,
        ),
      );
      final badWeights = await UpdateSystemConfig(repo)(
        const SystemConfig(
          duplicateRadiusMeters: 300,
          duplicateWindowMinutes: 120,
          duplicateMinTextSimilarity: 0.1,
          weightSeverity: 0,
          weightAge: 0,
          weightDistance: 0,
        ),
      );
      expect(badRadius.failureOrNull, isA<ValidationFailure>());
      expect(badWeights.failureOrNull, isA<ValidationFailure>());
      expect(repo.lastConfig, isNull);
    });

    test('guarda configuración válida y actualiza rol distinto', () async {
      final repo = FakeAdminRepository();
      final saved = await UpdateSystemConfig(repo)(
        const SystemConfig(
          duplicateRadiusMeters: 500,
          duplicateWindowMinutes: 1440,
          duplicateMinTextSimilarity: 0.2,
          weightSeverity: 0.6,
          weightAge: 0.2,
          weightDistance: 0.2,
        ),
      );
      expect(saved.isOk, isTrue);
      expect(repo.lastConfig?.duplicateRadiusMeters, 500);

      final roleRes = await UpdateAccountRole(repo)(
        UpdateAccountRoleParams(
          account: sampleAccount(role: UserRole.ciudadano),
          role: UserRole.rescatista,
        ),
      );
      expect(roleRes.isOk, isTrue);
      expect(repo.lastRole, UserRole.rescatista);
    });
  });
}
