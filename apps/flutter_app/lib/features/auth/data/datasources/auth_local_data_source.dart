import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../models/auth_session_model.dart';

/// Rol elegido antes de ir a Google/Facebook: se aplica al volver (la web
/// recarga la página, así que se guarda en el dispositivo).
class PendingSocialProfile {
  const PendingSocialProfile({
    required this.role,
    this.phone,
    this.coverageZone,
    this.anonymousToken,
  });

  final UserRole role;
  final String? phone;
  final String? coverageZone;

  /// Sesión anónima previa, para vincular sus reportes a la cuenta.
  final String? anonymousToken;
}

/// Datos de sesión guardados en el dispositivo. La sesión de Supabase (tokens)
/// la persiste `supabase_flutter`; aquí va el perfil en caché y las preferencias.
class AuthLocalDataSource {
  const AuthLocalDataSource(this._prefs);
  final SharedPreferences _prefs;

  static const _userKey = 'huellas.user';
  static const _rememberKey = 'huellas.session.remember';
  static const _startedKey = 'huellas.session.started';
  static const _pendingKey = 'huellas.social.pending';

  AppUser? readUser() {
    final raw = _prefs.getString(_userKey);
    if (raw == null) return null;
    try {
      return AppUserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUser(AppUser user) =>
      _prefs.setString(_userKey, jsonEncode(AppUserModel.toJson(user)));

  /// «Recordarme»: 30 días; si no, la sesión dura 24 h.
  Future<void> startSession({required bool rememberMe}) async {
    await _prefs.setBool(_rememberKey, rememberMe);
    await _prefs.setInt(_startedKey, DateTime.now().millisecondsSinceEpoch);
  }

  bool sessionExpiredByPolicy([DateTime? now]) {
    final started = _prefs.getInt(_startedKey);
    if (started == null) return false;
    final maxAge = (_prefs.getBool(_rememberKey) ?? true)
        ? const Duration(days: 30)
        : const Duration(hours: 24);
    final age = (now ?? DateTime.now()).difference(
      DateTime.fromMillisecondsSinceEpoch(started),
    );
    return age > maxAge;
  }

  Future<void> savePendingSocial(PendingSocialProfile pending) =>
      _prefs.setString(
        _pendingKey,
        jsonEncode({
          'role': pending.role.api,
          'phone': pending.phone,
          'coverageZone': pending.coverageZone,
          'anonymousToken': pending.anonymousToken,
        }),
      );

  PendingSocialProfile? readPendingSocial() {
    final raw = _prefs.getString(_pendingKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return PendingSocialProfile(
        role: UserRole.fromApi(json['role'] as String?),
        phone: json['phone'] as String?,
        coverageZone: json['coverageZone'] as String?,
        anonymousToken: json['anonymousToken'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearPendingSocial() => _prefs.remove(_pendingKey);

  Future<void> clear() async {
    for (final key in [_userKey, _rememberKey, _startedKey, _pendingKey]) {
      await _prefs.remove(key);
    }
  }
}
