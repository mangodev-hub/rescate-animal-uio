import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Fondo crema con manchas orgánicas suaves (como la referencia).
class SoftBlobBackground extends StatelessWidget {
  const SoftBlobBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.canvas)),
        Positioned(
          top: -90,
          right: -70,
          child: _blob(260, AppColors.forestSoft),
        ),
        Positioned(
          top: 360,
          left: -120,
          child: _blob(240, AppColors.forestTint),
        ),
        Positioned(bottom: -80, right: -60, child: _blob(220, AppColors.warm)),
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _blob(double size, Color color) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.75),
        shape: BoxShape.circle,
      ),
    ),
  );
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

/// Tarjeta héroe con degradado verde, marca «Huellas UIO.» e ilustración.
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
    final minHeight = compact ? 150.0 : 186.0;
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
              Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -60,
            child: _circle(
              150,
              const Color(0xFFB9D3A8).withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            right: compact ? 14 : 22,
            top: 0,
            bottom: 0,
            child: Center(
              child: _HeroIllustration(icon: icon, size: compact ? 104 : 128),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 150, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandWordmark(size: 26, onDark: true),
                const SizedBox(height: 8),
                Text(
                  tagline,
                  maxLines: 2,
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
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    chipText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.geist(
                      color: AppColors.forestDeep,
                      fontWeight: FontWeight.w700,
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
                color: const Color(0xFFDDE9D3),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6),
                  width: 4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(icon, size: size * 0.5, color: AppColors.forestDeep),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: _badge(Icons.favorite_rounded, AppColors.accent),
          ),
          Positioned(
            right: 0,
            bottom: 4,
            child: _badge(Icons.location_on_rounded, AppColors.forest),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, Color color) => Container(
    width: 36,
    height: 36,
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
    child: Icon(icon, size: 19, color: color),
  );
}

/// «Huellas UIO.» con el punto en terracota (eco del «Foodie.» de la referencia).
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 20, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final base = AppTheme.display(
      size,
      color: onDark ? Colors.white : AppColors.forestDeep,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'Huellas ', style: base),
          TextSpan(
            text: 'UIO',
            style: base.copyWith(
              color: onDark ? const Color(0xFFCFE3C0) : AppColors.leaf,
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
    return AnimatedOpacity(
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
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Row(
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
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          side: BorderSide(color: borderColor),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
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
        AppColors.forestDeep,
        AppColors.forestTint,
        AppColors.forestSoft,
        Icons.info_rounded,
      ),
      NoticeType.success => (
        AppColors.forestDeep,
        AppColors.forestSoft,
        AppColors.forestMist,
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
