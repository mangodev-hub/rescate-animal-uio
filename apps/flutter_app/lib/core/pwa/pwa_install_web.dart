import 'dart:js_interop';

// Funciones definidas en web/index.html, que captura `beforeinstallprompt`.
@JS('huellasCanInstall')
external JSBoolean _canInstall();

@JS('huellasIsStandalone')
external JSBoolean _isStandalone();

@JS('huellasInstall')
external JSPromise<JSString> _install();

enum PwaInstallResult { accepted, dismissed, unavailable, alreadyInstalled }

abstract final class PwaInstaller {
  static bool get isSupported => true;

  static bool get canPrompt {
    try {
      return _canInstall().toDart;
    } catch (_) {
      return false;
    }
  }

  static bool get isStandalone {
    try {
      return _isStandalone().toDart;
    } catch (_) {
      return false;
    }
  }

  static Future<PwaInstallResult> prompt() async {
    if (isStandalone) return PwaInstallResult.alreadyInstalled;
    if (!canPrompt) return PwaInstallResult.unavailable;
    try {
      final outcome = (await _install().toDart).toDart;
      return outcome == 'accepted'
          ? PwaInstallResult.accepted
          : PwaInstallResult.dismissed;
    } catch (_) {
      return PwaInstallResult.unavailable;
    }
  }
}
