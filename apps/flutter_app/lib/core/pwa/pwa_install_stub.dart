enum PwaInstallResult { accepted, dismissed, unavailable, alreadyInstalled }

abstract final class PwaInstaller {
  static bool get isSupported => false;
  static bool get canPrompt => false;
  static bool get isStandalone => false;
  static Future<PwaInstallResult> prompt() async =>
      PwaInstallResult.unavailable;
}
