import 'package:flutter/material.dart';

/// Paleta de Huellas UIO (rediseño 2026): base neutra gris perla, tarjetas
/// blancas, acciones en negro grafito (píldoras) y superficies de vidrio
/// esmerilado. El verde queda como único acento de marca y de estados
/// positivos; terracota y ladrillo se reservan para advertencias y urgencias.
///
/// Los nombres históricos (`forest`, `primary`, `leaf`…) se conservan para que
/// todas las pantallas adopten la paleta nueva sin cambiar su código.
abstract final class AppColors {
  // Fondos neutros
  static const canvas = Color(0xFFF1F1F3);
  static const sand = Color(0xFFEAEAED);
  static const sandDeep = Color(0xFFE2E2E6);
  static const surface = Color(0xFFFFFFFF);
  static const field = Color(0xFFF6F6F8);

  // Tinta
  static const ink = Color(0xFF111113);
  static const muted = Color(0xFF6B6B74);
  static const subtle = Color(0xFF9A9AA3);
  static const line = Color(0xFFE5E5EA);

  // Grafito (acciones). Antes «verde bosque».
  static const forest = Color(0xFF1C1C1F);
  static const forestDeep = Color(0xFF111113);
  static const forestSoft = Color(0xFFEDEDF0);
  static const forestTint = Color(0xFFF5F5F7);
  static const forestMist = Color(0xFFD4D4DA);
  static const primary = Color(0xFF111113);
  static const primaryHover = Color(0xFF000000);
  static const graphite = Color(0xFF26262A);

  // Verde de marca (acento y estados positivos)
  static const leaf = Color(0xFF17885A);
  static const leafSoft = Color(0xFFE3F4EB);
  static const leafLine = Color(0xFFBFE5D0);

  // Terracota (advertencias, «necesita ayuda»)
  static const terracotta = Color(0xFFD9824F);
  static const terracottaDeep = Color(0xFFAE5A2E);
  static const accent = Color(0xFFE0703F);
  static const warm = Color(0xFFFDF1E7);
  static const warmLine = Color(0xFFF1D9C4);

  // Ladrillo (errores / urgencias)
  static const brick = Color(0xFFC2412D);
  static const brickDeep = Color(0xFF9E3222);
  static const brickSoft = Color(0xFFFBEAE6);
  static const brickLine = Color(0xFFF0CFC7);

  // Vidrio esmerilado
  static const glassLight = Color(0xB8FFFFFF); // ~72 % blanco
  static const glassSheet = Color(0xEBFFFFFF); // ~92 % blanco para hojas flotantes
  static const glassLightBorder = Color(0x99FFFFFF);
  static const glassDark = Color(0xD9161618); // ~85 % grafito
  static const glassDarkBorder = Color(0x1FFFFFFF);

  /// Acción principal: píldora negra con un leve brillo superior.
  static const brandGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2A2A2E), ink],
  );

  /// Acción principal de reporte sobre el mapa: verde marca vivo.
  static const actionGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1B9665), Color(0xFF136E4A)],
  );

  /// Tarjetas destacadas oscuras (héroe, código de seguimiento).
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B2B30), ink, Color(0xFF0B0B0C)],
  );

  /// Acción urgente (reporte «Urgente»).
  static const urgentGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFD5523C), brickDeep],
  );

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: ink.withValues(alpha: 0.03),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> liftShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.14),
      blurRadius: 40,
      offset: const Offset(0, 18),
    ),
  ];

  static List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.22),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}
