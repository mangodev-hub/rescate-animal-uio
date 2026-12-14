import 'package:flutter/material.dart';

/// Paleta de Huellas UIO: «añil y cal».
///
/// Sale del Centro Histórico de Quito: paredes encaladas (fondos claros y
/// neutros) y balcones pintados de azul añil (la acción principal y lo
/// seleccionado). La gravedad usa los colores del triaje (verde, ámbar y
/// rojo), que la gente ya asocia con «estable», «atención» y «urgente».
///
/// Los nombres históricos (`forest`, `leaf`, `terracotta`…) se conservan para
/// que todas las pantallas adopten la paleta sin cambiar su código.
abstract final class AppColors {
  // Cal: fondos y superficies
  static const canvas = Color(0xFFF5F6F8);
  static const sand = Color(0xFFECEEF2);
  static const sandDeep = Color(0xFFE2E5EB);
  static const surface = Color(0xFFFFFFFF);
  static const field = Color(0xFFF0F2F5);

  // Tinta: texto de la familia del añil
  static const ink = Color(0xFF172036);
  static const muted = Color(0xFF5B6476);
  static const subtle = Color(0xFF8A92A3);
  static const line = Color(0xFFDDE1E8);

  // Añil: acción principal y selección
  static const anil = Color(0xFF24408E);
  static const anilDeep = Color(0xFF182C66);
  static const anilSoft = Color(0xFFE8EDF8);
  static const anilTint = Color(0xFFF2F5FB);
  static const anilLine = Color(0xFFC9D4EE);

  // Nombres históricos de la acción principal (ahora añil)
  static const forest = anil;
  static const forestDeep = anilDeep;
  static const forestSoft = anilSoft;
  static const forestTint = anilTint;
  static const forestMist = anilLine;
  static const primary = anil;
  static const primaryHover = anilDeep;
  static const graphite = ink;

  // Triaje verde: «Estable» y estados positivos
  static const leaf = Color(0xFF2F7D4F);
  static const leafSoft = Color(0xFFE6F2EA);
  static const leafLine = Color(0xFFBFDCC9);

  // Triaje ámbar: «Necesita ayuda» y advertencias
  static const terracotta = Color(0xFFE0A526); // franja y señales
  static const terracottaDeep = Color(0xFF8A5A00); // texto sobre fondo ámbar
  static const warm = Color(0xFFFCF1DC);
  static const warmLine = Color(0xFFF1DDB0);

  // Triaje rojo: «Urgente» y errores
  static const brick = Color(0xFFC8322B);
  static const brickDeep = Color(0xFF9E2620);
  static const brickSoft = Color(0xFFFBE7E5);
  static const brickLine = Color(0xFFF2C9C5);

  /// Marca de campo obligatorio.
  static const accent = brick;

  /// Sombra única para lo que flota sobre el mapa o una foto. Las tarjetas
  /// del contenido no llevan sombra: se separan con un borde fino.
  static List<BoxShadow> floatShadow = [
    BoxShadow(
      color: ink.withValues(alpha: 0.16),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  /// Sin sombra: las tarjetas usan borde ([line]).
  static const List<BoxShadow> cardShadow = [];

  /// Hojas y paneles que se superponen al contenido.
  static List<BoxShadow> get liftShadow => floatShadow;

  /// Los botones no llevan sombra.
  static const List<BoxShadow> buttonShadow = [];
}
