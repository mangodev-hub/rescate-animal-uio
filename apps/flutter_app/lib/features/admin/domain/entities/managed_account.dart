import '../../../auth/domain/entities/app_user.dart';

/// Cuenta de rescatista o fundación que el administrador puede verificar (RF01).
class ManagedAccount {
  const ManagedAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
    required this.reportsCount,
    this.phone,
    this.coverageZone,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final AccountStatus status;
  final DateTime createdAt;
  final int reportsCount;
  final String? phone;
  final String? coverageZone;

  bool get isVerified => status == AccountStatus.activo;
}

/// Filtros de la bandeja de verificación.
enum AccountFilter {
  pendientes('PENDIENTE_VERIFICACION'),
  verificadas('ACTIVO'),
  todas('');

  const AccountFilter(this.api);
  final String api;
}
