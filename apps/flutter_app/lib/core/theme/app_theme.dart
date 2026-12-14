import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static TextStyle display(
    double size, {
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w800,
  }) => GoogleFonts.overpass(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: -0.01 * size,
    height: 1.15,
  );

  static TextStyle mono(
    double size, {
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w700,
  }) => GoogleFonts.overpassMono(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: 1.5,
  );

  /// Radios con jerarquía: etiquetas < botones y campos < tarjetas < hojas.
  static const tagRadius = 6.0;
  static const fieldRadius = 10.0;
  static const buttonRadius = 10.0;
  static const cardRadius = 14.0;
  static const sheetRadius = 20.0;

  static const _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(buttonRadius)),
  );

  /// Texto corrido: Atkinson Hyperlegible Next, diseñada para leerse con
  /// facilidad (útil en la calle, bajo el sol y con prisa).
  static TextStyle body({
    double size = 15,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => GoogleFonts.atkinsonHyperlegibleNext(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.anil,
        primary: AppColors.anil,
        onPrimary: Colors.white,
        secondary: AppColors.leaf,
        onSecondary: Colors.white,
        error: AppColors.brick,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
      ),
      scaffoldBackgroundColor: AppColors.canvas,
    );

    // Se aplica la familia de texto a todo el tema (la llamada también
    // registra y descarga la fuente).
    final bodyTheme = base.textTheme.apply(
      fontFamily: GoogleFonts.atkinsonHyperlegibleNext().fontFamily,
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonText = GoogleFonts.overpass(
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );

    return base.copyWith(
      textTheme: bodyTheme.copyWith(
        headlineLarge: display(30),
        headlineMedium: display(26),
        headlineSmall: display(22),
        titleLarge: display(19, weight: FontWeight.w700),
        titleMedium: GoogleFonts.overpass(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.ink,
        centerTitle: false,
        titleTextStyle: display(17, weight: FontWeight.w700),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.subtle, fontSize: 15),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        prefixIconColor: AppColors.subtle,
        suffixIconColor: AppColors.subtle,
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.anil, 1.6),
        errorBorder: border(AppColors.brick, 1.2),
        focusedErrorBorder: border(AppColors.brick, 1.5),
        disabledBorder: border(AppColors.line.withValues(alpha: 0.6)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.anil,
          foregroundColor: Colors.white,
          shape: _buttonShape,
          minimumSize: const Size(0, 52),
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.line),
          shape: _buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          shape: _buttonShape,
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: AppColors.forestMist, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.anil
              : Colors.transparent,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.anil
              : AppColors.forestMist,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        actionTextColor: Colors.white,
        contentTextStyle: GoogleFonts.atkinsonHyperlegibleNext(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(sheetRadius),
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(tagRadius),
        ),
        textStyle: GoogleFonts.atkinsonHyperlegibleNext(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.anil,
        linearTrackColor: AppColors.sandDeep,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
      // iOS conserva su transición nativa (valor por defecto).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
