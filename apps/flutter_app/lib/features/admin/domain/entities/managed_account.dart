import '../../../auth/domain/entities/app_user.dart';

/// Cuenta de usuario gestionable desde el panel administrativo (RF01 / HU13).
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

/// Filtros de la bandeja de administración de cuentas (RF01 / HU13).
enum AccountFilter {
  pendientes('PENDIENTE_VERIFICACION', includeAll: false),
  verificadas('ACTIVO', includeAll: false),
  todasRescate('', includeAll: false),
  todosUsuarios('', includeAll: true);

  const AccountFilter(this.api, {required this.includeAll});
  final String api;
  final bool includeAll;
}
