import 'dart:js_interop';

extension type _BrowserLocation(JSObject _) implements JSObject {
  external void assign(JSString url);
}

@JS('window.location')
external _BrowserLocation get _location;

/// Navega la pestaña actual a [url] usando `window.location.assign` en lugar
/// de `window.open(..., 'noopener')`, evitando que el bloqueador de ventanas
/// emergentes detenga en silencio el login con Google o Facebook.
bool navigateBrowser(String url) {
  _location.assign(url.toJS);
  return true;
}
