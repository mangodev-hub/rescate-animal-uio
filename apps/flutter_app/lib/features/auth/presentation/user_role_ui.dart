import '../domain/entities/app_user.dart';

extension UserRoleUi on UserRole {
  String get label => switch (this) {
    UserRole.ciudadano => 'Ciudadano',
    UserRole.rescatista => 'Rescatista',
    UserRole.fundacion => 'Fundación',
    UserRole.admin => 'Administrador',
  };

  String get hint => switch (this) {
    UserRole.ciudadano => 'Reporto y sigo mis casos',
    UserRole.rescatista => 'Atiendo alertas en mi zona',
    UserRole.fundacion => 'Albergue u organización',
    UserRole.admin => 'Gestiona la plataforma',
  };
}
