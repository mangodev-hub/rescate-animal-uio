// RNF03: instalación de la PWA. En móvil nativo no aplica (stub).
export 'pwa_install_stub.dart'
    if (dart.library.js_interop) 'pwa_install_web.dart';
