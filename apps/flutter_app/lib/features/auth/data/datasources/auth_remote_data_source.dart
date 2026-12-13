import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_user.dart';
import '../models/auth_session_model.dart';

typedef ProfileResponse = ({AppUser user, String? message});

/// Endpoints del backend para el perfil de la app (rol y verificación). La
/// identidad la maneja Supabase Auth; aquí viaja su access token.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);
  final ApiClient _api;

  /// `GET /api/v1/auth/me`: rol y estado ACTUALES de la cuenta.
  Future<ProfileResponse> me() async =>
      ProfileModel.fromJson(await _api.get('/api/v1/auth/me'));

  /// Primer ingreso con Google/Facebook: elegir rol (y contacto si es rescatista).
  Future<ProfileResponse> completeProfile({
    required UserRole role,
    String? phone,
    String? coverageZone,
  }) async => ProfileModel.fromJson(
    await _api.post('/api/v1/auth/profile', {
      'role': role.api,
      'phone': ?phone,
      'coverageZone': ?coverageZone,
    }),
  );

  /// RF02: pasa a la cuenta los reportes hechos con la sesión anónima anterior.
  Future<void> claimAnonymousReports(String anonymousToken) async {
    await _api.post('/api/v1/user/claim-anonymous-reports', {
      'anonymousToken': anonymousToken,
    });
  }

  /// Elimina definitivamente la cuenta del usuario autenticado (`DELETE /api/v1/auth/me`).
  Future<String> deleteAccount() async {
    final response = await _api.delete('/api/v1/auth/me');
    return (response['message'] as String?) ?? 'Tu cuenta fue eliminada.';
  }
}
