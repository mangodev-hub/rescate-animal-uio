import 'package:flutter/foundation.dart';

/// Configuración por `--dart-define`:
///   flutter run -d chrome --dart-define=API_URL=http://localhost:3000
///   --dart-define=PUBLIC_APP_URL=https://mi-dominio.ec
///   --dart-define=SOCIAL_PROVIDERS=google,facebook   (solo los habilitados en Supabase)
///   --dart-define=SUPABASE_URL=… --dart-define=SUPABASE_PUBLISHABLE_KEY=…
///
/// La URL y la publishable key de Supabase son públicas por diseño (la seguridad
/// está en RLS y en el backend), así que tienen como valor por defecto el proyecto
/// HuellasUIO. La secret key NUNCA va en la app.
abstract final class AppConfig {
  static const _apiUrl = String.fromEnvironment('API_URL');
  static const _publicAppUrl = String.fromEnvironment('PUBLIC_APP_URL');

  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lcmgopunwrtdhuxdwfjk.supabase.co',
  );
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_bEamtzoAiAs1Of75A8gRQA_cD_xGYnR',
  );

  /// RF01: proveedores sociales habilitados en Supabase (Authentication →
  /// Providers). En HuellasUIO ya están activos Google y Facebook; se pueden
  /// ocultar con `--dart-define=SOCIAL_PROVIDERS=` (vacío).
  static const _socialProviders = String.fromEnvironment(
    'SOCIAL_PROVIDERS',
    defaultValue: 'google,facebook',
  );

  /// Contraseña de las cuentas de prueba del seed, SOLO para demostraciones
  /// locales: `--dart-define=DEMO_PASSWORD=…`. Sin ella (valor por defecto) la
  /// app no muestra los accesos de prueba ni incluye ninguna contraseña.
  static const demoPassword = String.fromEnvironment('DEMO_PASSWORD');
  static bool get showDemoAccounts => demoPassword.isNotEmpty;

  static bool get isGoogleSignInConfigured =>
      _socialProviders.split(',').map((p) => p.trim()).contains('google');
  static bool get isFacebookLoginConfigured =>
      _socialProviders.split(',').map((p) => p.trim()).contains('facebook');

  /// Esquema de deep link de Android/iOS para volver del login social.
  static const mobileAuthCallback = 'io.huellasuio.app://login-callback/';

  static String get apiUrl {
    if (_apiUrl.isNotEmpty) return _stripSlash(_apiUrl);
    // El emulador de Android accede al host mediante 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  /// URL pública de la app web, usada en el enlace de WhatsApp (RF07) y en los
  /// enlaces de los correos (confirmación y recuperación de contraseña).
  static String? get publicAppUrl {
    if (_publicAppUrl.isNotEmpty) return _stripSlash(_publicAppUrl);
    if (kIsWeb) return Uri.base.origin;
    return null;
  }

  /// A dónde vuelve el enlace de un correo de Supabase. Debe estar en
  /// Authentication → URL Configuration → Redirect URLs.
  static String? emailRedirect(String path) {
    final base = publicAppUrl;
    return base == null ? null : '$base$path';
  }

  /// A dónde vuelve el navegador tras Google/Facebook.
  static String get oauthRedirect =>
      kIsWeb ? '${Uri.base.origin}/cuenta' : mobileAuthCallback;

  static String trackingLink(String code) {
    final base = publicAppUrl;
    return base == null ? code : '$base/seguimiento/$code';
  }

  static String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http') ||
        path.startsWith('blob:') ||
        path.startsWith('data:')) {
      return path;
    }
    return '$apiUrl$path';
  }

  static String _stripSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;
}
