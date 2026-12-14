import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'motion_widgets.dart';

/// Fondo de las pantallas: cal lisa, sin halos ni texturas.
class PageBackground extends StatelessWidget {
  const PageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: AppColors.canvas, child: child);
  }
}

/// Superficie opaca que flota sobre el mapa o una foto: borde fino y una
/// sola sombra corta para separarla de lo que hay detrás.
class FloatingSurface extends StatelessWidget {
  const FloatingSurface({
    super.key,
    required this.child,
    this.dark = false,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppTheme.cardRadius),
    ),
    this.padding = EdgeInsets.zero,
    this.shadow = true,
  });

  final Widget child;
  final bool dark;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? AppColors.ink : AppColors.surface,
        borderRadius: borderRadius,
        border: dark ? null : Border.all(color: AppColors.line),
        boxShadow: shadow ? AppColors.floatShadow : null,
      ),
      child: child,
    );
  }
}

/// Encabezado de pantalla: título y una línea opcional que explica la pantalla.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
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
              Text(title, style: AppTheme.display(26)),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    subtitle!,
                    style: AppTheme.body(
                      color: AppColors.muted,
                      size: 15,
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

/// Relleno vertical de una pantalla con scroll. La barra de navegación
/// inferior ya reserva su espacio, así que basta un margen final corto.
EdgeInsets pageScrollPadding(BuildContext context, {double top = 16}) {
  return EdgeInsets.only(top: top, bottom: 32);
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

/// Bloque de marca añil para pantallas sueltas (p. ej. restablecer contraseña).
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
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 18 : 22),
      decoration: BoxDecoration(
        color: AppColors.anil,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandWordmark(size: compact ? 22 : 24, onDark: true),
                const SizedBox(height: 8),
                Text(
                  tagline,
                  style: AppTheme.body(
                    color: Colors.white,
                    size: compact ? 14.5 : 15.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  chipText,
                  style: AppTheme.body(
                    color: AppColors.anilLine,
                    size: 13,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, color: AppColors.anilLine, size: compact ? 32 : 40),
        ],
      ),
    );
  }
}

/// «Huellas UIO» en un solo color, con la huella como marca.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 20, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? Colors.white : AppColors.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.pets_rounded,
          size: size * 0.95,
          color: onDark ? Colors.white : AppColors.anil,
        ),
        SizedBox(width: size * 0.3),
        Text(
          'Huellas UIO',
          style: AppTheme.display(size, color: color, weight: FontWeight.w800),
        ),
      ],
    );
  }
}

/// Acción principal de cada pantalla: bloque sólido (añil por defecto).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.color = AppColors.anil,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    const radius = BorderRadius.all(Radius.circular(AppTheme.buttonRadius));
    return TapBounce(
      enabled: enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.55,
        child: Material(
          color: color,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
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
                      : Padding(
                          key: ValueKey('label-$label'),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[
                                Icon(icon, color: Colors.white, size: 20),
                                const SizedBox(width: 10),
                              ],
                              Flexible(
                                child: Text(
                                  label,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.overpass(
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

/// Acción secundaria: fondo blanco y borde fino.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.foreground = AppColors.ink,
    this.background = AppColors.surface,
    this.borderColor = AppColors.line,
    this.height = 50,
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: GoogleFonts.overpass(
              fontSize: 15,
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
                  const SizedBox(width: 8),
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

/// Opción seleccionable (filtros y condiciones). Seleccionada: añil sólido.
class SelectableChip extends StatelessWidget {
  const SelectableChip({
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
    const radius = BorderRadius.all(Radius.circular(8));
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected ? AppColors.anil : AppColors.surface,
          borderRadius: radius,
          border: Border.all(color: selected ? AppColors.anil : AppColors.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(icon == null ? 14 : 10, 10, 14, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 18,
                      color: selected ? Colors.white : AppColors.anil,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppTheme.body(
                      weight: FontWeight.w600,
                      size: 14.5,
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

/// Tarjeta de contenido: blanca, borde fino, sin sombra.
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
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

/// Etiqueta de estado (gravedad, estado del caso, verificación).
class StatusTag extends StatelessWidget {
  const StatusTag({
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
      style: AppTheme.body(color: color, size: 13, weight: FontWeight.w700),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.tagRadius),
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
        AppColors.anilDeep,
        AppColors.anilTint,
        AppColors.anilLine,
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
        borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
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
                      style: AppTheme.body(
                        color: fg,
                        weight: FontWeight.w700,
                        size: 14.5,
                      ),
                    ),
                  ),
                Text(
                  message,
                  style: AppTheme.body(color: fg, size: 14, height: 1.4),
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
            style: AppTheme.body(color: AppColors.muted, size: 13.5),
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
            semanticsLabel: ' (obligatorio)',
            style: GoogleFonts.overpass(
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
          color: AppColors.anilLine,
          size: 32,
        ),
      ),
    );
  }
}

/// Avance del flujo de reporte en 3 pasos (Foto, Detalles, Código).
class ReportStepIndicator extends StatelessWidget {
  const ReportStepIndicator({super.key, required this.currentStep});

  /// Paso actual: `1` (Foto), `2` (Detalles) o `3` (Código).
  final int currentStep;

  static const _steps = ['Foto', 'Detalles', 'Código'];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Paso $currentStep de ${_steps.length}: ${_steps[currentStep - 1]}',
      child: ExcludeSemantics(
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
                    color: i + 1 < currentStep
                        ? AppColors.anil
                        : AppColors.line,
                  ),
                ),
            ],
          ],
        ),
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
    final filled = completed || active;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? AppColors.anil : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: filled ? AppColors.anil : AppColors.line,
              width: 1.5,
            ),
          ),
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
                    style: GoogleFonts.overpass(
                      color: filled ? Colors.white : AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTheme.body(
            size: 13.5,
            weight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.ink : AppColors.muted,
          ),
        ),
      ],
    );
  }
}
