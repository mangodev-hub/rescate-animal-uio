import '../../domain/entities/app_user.dart';

/// Mapeo JSON ⇄ entidad del usuario.
class AppUserModel {
  static AppUser fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    email: (json['email'] as String?) ?? '',
    role: UserRole.fromApi(json['role'] as String?),
    status: AccountStatus.fromApi(json['status'] as String?),
    coverageZone: json['coverageZone'] as String?,
    emailVerified: (json['emailVerified'] as bool?) ?? true,
    profileCompleted: (json['profileCompleted'] as bool?) ?? true,
  );

  static Map<String, dynamic> toJson(AppUser user) => {
    'id': user.id,
    'name': user.name,
    'email': user.email,
    'role': user.role.api,
    'status': user.status.api,
    'coverageZone': user.coverageZone,
    'emailVerified': user.emailVerified,
    'profileCompleted': user.profileCompleted,
  };
}

/// Respuesta `{ message, user }` de `/auth/me` y `/auth/profile`.
class ProfileModel {
  static ({AppUser user, String? message}) fromJson(
    Map<String, dynamic> json,
  ) => (
    user: AppUserModel.fromJson(json['user'] as Map<String, dynamic>),
    message: json['message'] as String?,
  );
}
