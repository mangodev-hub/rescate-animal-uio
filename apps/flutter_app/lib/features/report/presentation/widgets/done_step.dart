import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/huellas_mascot.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../domain/entities/entities.dart';

/// RF07 (HU07): confirmación con código de seguimiento y acciones rápidas.
class DoneStep extends StatefulWidget {
  const DoneStep({
    super.key,
    required this.created,
    required this.location,
    required this.onNewReport,
  });

  final CreatedReport created;
  final LocationData location;
  final VoidCallback onNewReport;

  @override
  State<DoneStep> createState() => _DoneStepState();
}

class _DoneStepState extends State<DoneStep> {
  bool _copied = false;

  String get _code => widget.created.trackingCode;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _code));
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Código copiado al portapapeles.')),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _shareWhatsApp() async {
    final link = AppConfig.trackingLink(_code);
    final text = link == _code
        ? 'Reporté un animal en riesgo en Quito con Huellas UIO 🐾. Código de seguimiento: $_code'
        : 'Reporté un animal en riesgo en Quito con Huellas UIO 🐾. Sigue el caso aquí: $link (código $_code)';
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final linked = widget.created.linkedToTrackingCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: PopIn(
            child: Container(
              width: 136,
              height: 136,
              alignment: Alignment.center,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const HuellasMascot(mood: MascotMood.happy, size: 112),
                  Positioned(
                    right: -2,
                    bottom: 2,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.leaf,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: AppColors.buttonShadow,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '¡Reporte enviado!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          linked != null
              ? widget.created.message
              : 'Los rescatistas cercanos ya pueden ver tu reporte.',
          textAlign: TextAlign.center,
          style: GoogleFonts.atkinsonHyperlegibleNext(
            color: AppColors.muted,
            fontSize: 15,
            height: 1.45,
          ),
        ),
        if (linked == null &&
            widget.created.message.contains('por verificar')) ...[
          const SizedBox(height: 14),
          NoticeBanner(
            type: NoticeType.warning,
            message: widget.created.message,
          ),
        ],
        const SizedBox(height: 22),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          offset: const Offset(0, 16),
          child: AppCard(
            child: Column(
              children: [
                Text(
                  'Tu código de seguimiento',
                  style: GoogleFonts.atkinsonHyperlegibleNext(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.forestTint,
                    borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
                    border: Border.all(color: AppColors.forestMist),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SelectableText(
                      _code,
                      style: AppTheme.mono(30).copyWith(letterSpacing: 5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Guárdalo: es la forma de seguir tu reporte sin crear una cuenta.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.atkinsonHyperlegibleNext(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: _copied ? '¡Copiado!' : 'Copiar código',
                        icon: _copied
                            ? Icons.check_rounded
                            : Icons.copy_rounded,
                        height: 50,
                        onPressed: _copy,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SecondaryButton(
                        label: 'WhatsApp',
                        icon: Icons.share_rounded,
                        height: 50,
                        foreground: Colors.white,
                        background: const Color(0xFF1FA855),
                        borderColor: const Color(0xFF1FA855),
                        onPressed: _shareWhatsApp,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          delay: const Duration(milliseconds: 200),
          offset: const Offset(0, 16),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.place_rounded, color: AppColors.forest),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.location.sector,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'Ver el estado de mi reporte',
          icon: Icons.track_changes_rounded,
          onPressed: () => context.go('/seguimiento/$_code'),
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Hacer otro reporte',
          icon: Icons.add_a_photo_outlined,
          onPressed: widget.onNewReport,
        ),
      ],
    );
  }
}
