import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/error/failures.dart';
import 'package:huellas_uio/features/admin/domain/usecases/revoke_verification.dart';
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
}
