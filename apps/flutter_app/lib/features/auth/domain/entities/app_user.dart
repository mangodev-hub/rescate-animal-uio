/// RF01 (HU01): roles del sistema.
enum UserRole {
  ciudadano('CIUDADANO'),
  rescatista('RESCATISTA'),
  fundacion('FUNDACION'),
  admin('ADMIN');

  const UserRole(this.api);
  final String api;

  /// Rescatistas y fundaciones deben dar teléfono y zona, y quedan pendientes de verificación.
  bool get requiresVerification => this == rescatista || this == fundacion;

  /// Roles con acceso al panel de rescate (si además están ACTIVOS).
  bool get canRescue =>
      this == rescatista || this == fundacion || this == admin;

  static UserRole fromApi(String? value) => values.firstWhere(
    (r) => r.api == value,
    orElse: () => UserRole.ciudadano,
  );
}

enum AccountStatus {
  activo('ACTIVO'),
  pendienteVerificacion('PENDIENTE_VERIFICACION');

  const AccountStatus(this.api);
  final String api;

  static AccountStatus fromApi(String? value) => values.firstWhere(
    (s) => s.api == value,
    orElse: () => AccountStatus.activo,
  );
}

enum SocialProvider {
  google('GOOGLE'),
  facebook('FACEBOOK');

  const SocialProvider(this.api);
  final String api;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.coverageZone,
    this.emailVerified = true,
    this.profileCompleted = true,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final AccountStatus status;
  final String? coverageZone;

  /// RF01: correo confirmado con el enlace que envía Supabase Auth.
  final bool emailVerified;

  /// `false` hasta elegir rol en el primer ingreso con Google/Facebook.
  final bool profileCompleted;

  bool get isActive => status == AccountStatus.activo;
  bool get isPendingVerification =>
      status == AccountStatus.pendienteVerificacion;
  bool get isVerifiedRescuer => role.canRescue && isActive;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}
