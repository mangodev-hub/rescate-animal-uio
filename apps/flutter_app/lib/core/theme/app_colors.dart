import 'package:flutter/material.dart';

/// Paleta oficial de Huellas UIO (heredada de la PWA en React):
/// verde bosque para acciones, terracota como acento cálido,
/// ladrillo para emergencias y fondos crema/arena.
abstract final class AppColors {
  // Fondos crema / arena
  static const canvas = Color(0xFFFDFBF7);
  static const sand = Color(0xFFF9F6F0);
  static const sandDeep = Color(0xFFEFEAE1);
  static const surface = Color(0xFFFFFFFF);
  static const field = Color(0xFFF4F2EC);

  // Carbón cálido
  static const ink = Color(0xFF1C2421);
  static const muted = Color(0xFF5C6660);
  static const line = Color(0xFFE6E1DA);

  // Verde bosque (acción)
  static const forest = Color(0xFF2D4A3E);
  static const forestDeep = Color(0xFF233B31);
  static const forestSoft = Color(0xFFE7EDE8);
  static const forestTint = Color(0xFFF1F4F0);
  static const forestMist = Color(0xFFC9D6CD);
  static const primary = Color(0xFF24513F);
  static const primaryHover = Color(0xFF183D2F);
  static const leaf = Color(0xFF2D8060);

  // Terracota (acento)
  static const terracotta = Color(0xFFC87A53);
  static const terracottaDeep = Color(0xFFA85F3D);
  static const accent = Color(0xFFD66D43);
  static const warm = Color(0xFFFBF3E9);
  static const warmLine = Color(0xFFEBDCC9);

  // Ladrillo (errores / urgencias)
  static const brick = Color(0xFFB54A3A);
  static const brickDeep = Color(0xFF993B2D);
  static const brickSoft = Color(0xFFF7E9E5);
  static const brickLine = Color(0xFFEAD3CD);

  /// Degradado principal (estilo de la referencia: verde profundo → verde hoja).
  static const brandGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [forestDeep, primary, leaf],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [forestDeep, primary, Color(0xFF3E7A5B)],
  );

  static const urgentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [terracottaDeep, accent],
  );

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
    BoxShadow(
      color: ink.withValues(alpha: 0.04),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> liftShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.09),
      blurRadius: 45,
      offset: const Offset(0, 18),
    ),
  ];

  static List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: primary.withValues(alpha: 0.32),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
}
