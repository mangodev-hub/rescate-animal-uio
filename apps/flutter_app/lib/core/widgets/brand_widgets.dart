import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'motion_widgets.dart';

/// Fondo gris perla con dos halos difusos (verde de marca y cálido): dan
/// profundidad y algo que «esmerilar» a las superficies de vidrio.
class SoftBlobBackground extends StatelessWidget {
  const SoftBlobBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.canvas)),
        Positioned(
          top: -120,
          right: -90,
          child: _halo(320, AppColors.leafSoft),
        ),
        Positioned(
          top: 420,
          left: -150,
          child: _halo(300, AppColors.surface),
        ),
        Positioned(bottom: -110, right: -80, child: _halo(260, AppColors.warm)),
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _halo(double size, Color color) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    ),
  );
}

/// Superficie de vidrio esmerilado: desenfoca lo que está detrás y lo cubre
/// con un velo claro u oscuro y un borde fino de luz.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.dark = false,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding = EdgeInsets.zero,
    this.blur = 18,
    this.shadow = true,
  });

  final Widget child;
  final bool dark;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final double blur;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: dark ? 0.28 : 0.08),
                  blurRadius: dark ? 30 : 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? AppColors.glassDark : AppColors.glassLight,
              borderRadius: borderRadius,
              border: Border.all(
                color: dark
                    ? AppColors.glassDarkBorder
                    : AppColors.glassLightBorder,
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Botón circular de vidrio (volver, favorito…) para colocar sobre fotos y
/// mapas, como los de la referencia.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 44,
    this.dark = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassSurface(
        dark: dark,
        borderRadius: BorderRadius.circular(size),
        blur: 12,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size,
              child: Icon(
                icon,
                size: size * 0.45,
                color: dark ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Encabezado de pantalla al estilo de la referencia: saludo pequeño, título
/// grande y un elemento opcional a la derecha (avatar o acción).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    eyebrow!,
                    style: GoogleFonts.geist(
                      color: AppColors.muted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              Text(title, style: AppTheme.display(24)),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    subtitle!,
                    style: GoogleFonts.geist(
                      color: AppColors.muted,
                      fontSize: 14.5,
                      height: 1.4,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

/// Avatar circular con iniciales (o ícono) sobre fondo grafito.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, this.name, this.size = 44});

  final String? name;
  final double size;

  String get _initials {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final initials = _initials;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: AppColors.cardShadow,
      ),
      child: initials.isEmpty
          ? Icon(Icons.person_rounded, color: Colors.white, size: size * 0.5)
          : Text(
              initials,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.36,
              ),
            ),
    );
  }
}

/// Relleno vertical de una pantalla con scroll. En móvil suma el espacio que
/// ocupa la barra de navegación flotante (el contenido pasa por detrás de su vidrio).
EdgeInsets pageScrollPadding(BuildContext context, {double top = 16}) {
  final isWide = MediaQuery.sizeOf(context).width >= 900;
  final bottom = isWide ? 40.0 : 112.0 + MediaQuery.paddingOf(context).bottom;
  return EdgeInsets.only(top: top, bottom: bottom);
}

/// Centra el contenido con un ancho máximo cómodo en escritorio.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 20),
          child: child,
        ),
      ),
    );
  }
}

/// Tarjeta héroe grafito con marca «Huellas UIO.», etiqueta de vidrio e
/// ilustración circular.
class BrandHeroBanner extends StatelessWidget {
  const BrandHeroBanner({
    super.key,
    required this.tagline,
    required this.chipText,
    this.icon = Icons.pets_rounded,
    this.compact = false,
  });

  final String tagline;
  final String chipText;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // Altura mínima (no fija): el banner crece si la fuente o el texto ocupan más.
    final minHeight = compact ? 140.0 : 176.0;
    // En teléfonos la ilustración se reduce para dejar espacio al texto, y en
    // los muy estrechos (≤ 360 px) se oculta.
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 460;
    final showIllustration = width > 360;
    final illustration = switch ((compact, narrow)) {
      (true, true) => 72.0,
      (true, false) => 100.0,
      (false, true) => 86.0,
      (false, false) => 124.0,
    };
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.liftShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Positioned(
            right: -40,
            top: -30,
            child: _circle(
              compact ? 170 : 210,
              Colors.white.withValues(alpha: 0.06),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -60,
            child: _circle(150, AppColors.leaf.withValues(alpha: 0.22)),
          ),
          if (showIllustration)
            Positioned(
              right: compact ? 14 : 20,
              top: 0,
              bottom: 0,
              child: Center(
                child: _HeroIllustration(icon: icon, size: illustration),
              ),
            ),
          Padding(
            // Deja libre el ancho de la ilustración (+ sus insignias y margen).
            padding: EdgeInsets.fromLTRB(
              22,
              20,
              showIllustration ? illustration + 44 : 22,
              20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandWordmark(size: narrow ? 23 : 26, onDark: true),
                const SizedBox(height: 8),
                Text(
                  tagline,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.geist(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: compact ? 14 : 15.5,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: compact ? 10 : 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Text(
                    chipText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.geist(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration({required this.icon, required this.size});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final badge = (size * 0.3).clamp(26.0, 36.0);
    return SizedBox(
      width: size + 20,
      height: size + 10,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 10,
            top: 5,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 6,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(icon, size: size * 0.5, color: AppColors.ink),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: _badge(Icons.favorite_rounded, AppColors.brick, badge),
          ),
          Positioned(
            right: 0,
            bottom: 4,
            child: _badge(Icons.location_on_rounded, AppColors.leaf, badge),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, Color color, double badge) => Container(
    width: badge,
    height: badge,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.15),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Icon(icon, size: badge * 0.53, color: color),
  );
}

/// «Huellas UIO.»: «UIO» en el verde de marca y el punto en terracota.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 20, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final base = AppTheme.display(
      size,
      color: onDark ? Colors.white : AppColors.ink,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'Huellas ', style: base),
          TextSpan(
            text: 'UIO',
            style: base.copyWith(
              color: onDark ? const Color(0xFF6FD9A6) : AppColors.leaf,
            ),
          ),
          TextSpan(
            text: '.',
            style: base.copyWith(color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}

/// Botón principal con degradado y sombra (estilo píldora de la referencia).
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.gradient = AppColors.brandGradient,
    this.height = 58,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Gradient gradient;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return TapBounce(
      enabled: enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.6,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(999),
            boxShadow: enabled ? AppColors.buttonShadow : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: height,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: loading
                        ? const SizedBox(
                            key: ValueKey('loading'),
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            key: ValueKey('label-$label'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[
                                Icon(icon, color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  label,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón secundario blanco con borde suave.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.foreground = AppColors.ink,
    this.background = AppColors.surface,
    this.borderColor = AppColors.line,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final Color foreground;
  final Color background;
  final Color borderColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TapBounce(
      enabled: onPressed != null,
      child: SizedBox(
        height: height,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            side: BorderSide(color: borderColor),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 6)],
                if (icon != null) ...[
                  Icon(icon, size: 18),
                  const SizedBox(width: 6),
                ],
                Text(label, maxLines: 1, softWrap: false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip seleccionable tipo píldora (filtros y condiciones).
class SelectablePill extends StatelessWidget {
  const SelectablePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.forest : AppColors.line,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(icon == null ? 16 : 12, 10, 16, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 18,
                      color: selected ? Colors.white : AppColors.forestDeep,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: GoogleFonts.geist(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.geist(
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      // En espacios estrechos el texto pasa a otra línea en vez de desbordar;
      // sin límite de ancho (p. ej. dentro de un Row) mantiene su tamaño natural.
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
            ],
            constraints.hasBoundedWidth ? Flexible(child: text) : text,
          ],
        ),
      ),
    );
  }
}

enum NoticeType { info, success, warning, error }

class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.message,
    this.type = NoticeType.info,
    this.title,
  });

  final String message;
  final String? title;
  final NoticeType type;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, Color border, IconData icon) = switch (type) {
      NoticeType.info => (
        AppColors.ink,
        AppColors.surface,
        AppColors.line,
        Icons.info_rounded,
      ),
      NoticeType.success => (
        AppColors.leaf,
        AppColors.leafSoft,
        AppColors.leafLine,
        Icons.check_circle_rounded,
      ),
      NoticeType.warning => (
        AppColors.terracottaDeep,
        AppColors.warm,
        AppColors.warmLine,
        Icons.warning_amber_rounded,
      ),
      NoticeType.error => (
        AppColors.brick,
        AppColors.brickSoft,
        AppColors.brickLine,
        Icons.error_rounded,
      ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      title!,
                      style: GoogleFonts.geist(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                Text(
                  message,
                  style: GoogleFonts.geist(
                    color: fg,
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: GoogleFonts.geist(color: AppColors.muted, fontSize: 13),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.trailing,
    this.required = false,
  });

  final String text;
  final Widget? trailing;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: Theme.of(context).textTheme.titleMedium),
        if (required)
          Text(
            ' *',
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class ReportPhoto extends StatelessWidget {
  const ReportPhoto({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.size,
  });

  final String? path;
  final BoxFit fit;
  final double? size;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      AppConfig.imageUrl(path),
      width: size,
      height: size,
      fit: fit,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: AppColors.sand,
        alignment: Alignment.center,
        child: const Icon(
          Icons.pets_rounded,
          color: AppColors.forestMist,
          size: 32,
        ),
      ),
    );
  }
}

/// Indicador de progreso de 3 pasos del flujo de reporte (Foto · Detalles · Código).
class ReportStepIndicator extends StatelessWidget {
  const ReportStepIndicator({super.key, required this.currentStep});

  /// Paso actual: `1` (Foto), `2` (Detalles) o `3` (Código).
  final int currentStep;

  static const _steps = ['Foto', 'Detalles', 'Código'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.line),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            _StepDot(
              number: i + 1,
              label: _steps[i],
              completed: i + 1 < currentStep,
              active: i + 1 == currentStep,
            ),
            if (i < _steps.length - 1)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: i + 1 < currentStep
                        ? AppColors.leaf
                        : AppColors.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.label,
    required this.completed,
    required this.active,
  });

  final int number;
  final String label;
  final bool completed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bg = completed
        ? AppColors.leaf
        : active
        ? AppColors.ink
        : AppColors.sand;
    final fg = (completed || active) ? Colors.white : AppColors.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: completed
                ? const Icon(
                    Icons.check_rounded,
                    key: ValueKey('done'),
                    size: 14,
                    color: Colors.white,
                  )
                : Text(
                    '$number',
                    key: ValueKey('num-$number'),
                    style: GoogleFonts.plusJakartaSans(
                      color: fg,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.geist(
            fontSize: 12.5,
            fontWeight: active || completed ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? AppColors.ink
                : completed
                ? AppColors.leaf
                : AppColors.muted,
          ),
        ),
      ],
    );
  }
}
