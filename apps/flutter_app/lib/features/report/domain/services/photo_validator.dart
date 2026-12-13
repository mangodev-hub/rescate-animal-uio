import 'dart:typed_data';

/// RF02: reglas de la foto del reporte. Solo JPEG y PNG, hasta 8 MB.
abstract final class PhotoValidator {
  static const maxBytes = 8 * 1024 * 1024;

  static const _png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  /// Tipo real según los "magic bytes" (no confía en la extensión), o `null`.
  static String? detectMime(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= _png.length) {
      for (var i = 0; i < _png.length; i++) {
        if (bytes[i] != _png[i]) return null;
      }
      return 'image/png';
    }
    return null;
  }

  /// Mensaje de error si la foto no cumple, o `null` si es válida.
  static String? validate(Uint8List bytes) {
    if (detectMime(bytes) == null) {
      return 'Formato no permitido. Solo se aceptan imágenes JPG y PNG (no videos ni otros archivos).';
    }
    if (bytes.length > maxBytes) {
      return 'La imagen supera los 8 MB. Elige una foto más liviana.';
    }
    return null;
  }
}
