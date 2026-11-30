import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';

/// RF02 (HU02) — Paso 1: foto desde cámara, galería o arrastrar y soltar.
class PhotoStep extends StatefulWidget {
  const PhotoStep({
    super.key,
    required this.uploading,
    required this.onPhoto,
    this.error,
  });

  final bool uploading;
  final String? error;
  final Future<void> Function(Uint8List bytes) onPhoto;

  @override
  State<PhotoStep> createState() => _PhotoStepState();
}

class _PhotoStepState extends State<PhotoStep> {
  final _picker = ImagePicker();
  bool _dragHover = false;

  static const _tips = [
    'Acércate solo si es seguro para ti.',
    'Procura que se vea el animal completo.',
    'Una foto es suficiente para empezar.',
  ];

  /// Arrastrar y soltar solo tiene sentido con mouse: computadores con Windows,
  /// macOS o Linux. En web, `defaultTargetPlatform` refleja el sistema del
  /// navegador, así que un celular (Android/iOS) no muestra esta opción.
  bool get _supportsDrop => switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.macOS ||
    TargetPlatform.linux => true,
    _ => false,
  };

  Future<void> _pick(ImageSource source) async {
    try {
      // La cámara siempre entrega una foto: se reduce para subirla rápido.
      // De la galería se toma el original para validar su formato real (sin GIF/HEIC/video).
      final file = source == ImageSource.camera
          ? await _picker.pickImage(
              source: source,
              preferredCameraDevice: CameraDevice.rear,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 82,
            )
          : await _picker.pickImage(source: source, requestFullMetadata: false);
      if (file == null) return;
      await widget.onPhoto(await file.readAsBytes());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir la cámara o la galería.'),
        ),
      );
    }
  }

  Future<void> _onDrop(DropDoneDetails details) async {
    setState(() => _dragHover = false);
    if (details.files.isEmpty || widget.uploading) return;
    await widget.onPhoto(await details.files.first.readAsBytes());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final intro = Column(
      crossAxisAlignment: isWide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          '¿Viste un animal en riesgo?',
          textAlign: isWide ? TextAlign.start : TextAlign.center,
          style: textTheme.headlineLarge?.copyWith(fontSize: isWide ? 44 : 30),
        ),
        const SizedBox(height: 10),
        Text(
          'Sube una foto y avisamos a los rescatistas cercanos. No necesitas cuenta.',
          textAlign: isWide ? TextAlign.start : TextAlign.center,
          style: GoogleFonts.geist(
            color: AppColors.muted,
            fontSize: 15.5,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < _tips.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisSize: isWide ? MainAxisSize.max : MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.forestSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    _tips[i],
                    style: GoogleFonts.geist(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final dropZone = _DropZone(
      enabled: _supportsDrop && !widget.uploading,
      hover: _dragHover,
      onHover: (v) => setState(() => _dragHover = v),
      onDrop: _onDrop,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CameraButton(
            uploading: widget.uploading,
            onTap: () => _pick(ImageSource.camera),
          ),
          const SizedBox(height: 20),
          if (widget.uploading)
            Text(
              'Analizando la foto con IA…',
              style: GoogleFonts.geist(
                fontWeight: FontWeight.w600,
                color: AppColors.forestDeep,
              ),
            )
          else ...[
            SizedBox(
              width: 260,
              child: PillButton(
                label: 'Escoger de la galería',
                icon: Icons.photo_library_outlined,
                onPressed: () => _pick(ImageSource.gallery),
              ),
            ),
            if (_supportsDrop) ...[
              const SizedBox(height: 14),
              Text(
                'o arrastra una foto aquí · JPG o PNG',
                style: GoogleFonts.geist(
                  color: AppColors.muted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BrandHeroBanner(
          tagline: 'Una foto basta para\nalertar a los rescatistas.',
          chipText: 'Sin cuenta · Rápido · Quito',
          icon: Icons.pets_rounded,
        ),
        const SizedBox(height: 26),
        if (widget.error != null) ...[
          NoticeBanner(message: widget.error!, type: NoticeType.error),
          const SizedBox(height: 16),
        ],
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: intro),
              const SizedBox(width: 48),
              Expanded(child: dropZone),
            ],
          )
        else ...[
          intro,
          const SizedBox(height: 14),
          dropZone,
        ],
      ],
    );
  }
}

class _CameraButton extends StatelessWidget {
  const _CameraButton({required this.uploading, required this.onTap});

  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tomar foto con la cámara',
      child: Container(
        width: 172,
        height: 172,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.heroGradient,
          boxShadow: AppColors.buttonShadow,
          border: Border.all(
            color: AppColors.forestSoft,
            width: 8,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: uploading ? null : onTap,
            child: Center(
              child: uploading
                  ? const SizedBox(
                      width: 42,
                      height: 42,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_camera_rounded,
                          color: Colors.white,
                          size: 42,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tomar foto',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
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

class _DropZone extends StatelessWidget {
  const _DropZone({
    required this.enabled,
    required this.hover,
    required this.onHover,
    required this.onDrop,
    required this.child,
  });

  final bool enabled;
  final bool hover;
  final ValueChanged<bool> onHover;
  final Future<void> Function(DropDoneDetails) onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final zone = CustomPaint(
      painter: _DashedRRectPainter(
        color: hover ? AppColors.leaf : AppColors.forestMist,
        radius: 32,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: BoxDecoration(
          color: hover
              ? AppColors.forestTint
              : AppColors.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(32),
        ),
        child: child,
      ),
    );
    if (!enabled) return zone;
    return DropTarget(
      onDragEntered: (_) => onHover(true),
      onDragExited: (_) => onHover(false),
      onDragDone: onDrop,
      child: zone,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 8), paint);
        distance += 14;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}
