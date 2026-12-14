import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/map_widgets.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../domain/entities/entities.dart';

/// RF02 (HU02) — Paso 1: Mapa Vivo de Quito + Glassmorphism Flotante (móvil)
/// y vista de dos columnas con arrastrar-soltar en escritorio.
class PhotoStep extends StatefulWidget {
  const PhotoStep({
    super.key,
    required this.uploading,
    required this.onPhoto,
    required this.location,
    required this.detectingLocation,
    required this.onDetectLocation,
    required this.onTrackCode,
    this.error,
  });

  final bool uploading;
  final Future<void> Function(Uint8List bytes) onPhoto;
  final LocationData location;
  final bool detectingLocation;
  final VoidCallback onDetectLocation;
  final VoidCallback onTrackCode;
  final String? error;

  @override
  State<PhotoStep> createState() => _PhotoStepState();
}

class _PhotoStepState extends State<PhotoStep> {
  final _picker = ImagePicker();
  final _mapController = MapController();
  bool _dragHover = false;
  bool _tipsExpanded = false;

  static const _tips = [
    'Acércate solo si es seguro para ti.',
    'Procura que se vea el animal completo.',
    'Una foto es suficiente para empezar.',
  ];

  bool get _isDesktopPlatform => switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.macOS ||
    TargetPlatform.linux => true,
    _ => false,
  };

  @override
  void didUpdateWidget(covariant PhotoStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location.latitude != widget.location.latitude ||
        oldWidget.location.longitude != widget.location.longitude) {
      try {
        _mapController.move(
          LatLng(widget.location.latitude, widget.location.longitude),
          15.5,
        );
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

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
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final supportsDrop = isWide && _isDesktopPlatform;
    return isWide
        ? _buildDesktop(context, supportsDrop)
        : _buildMobileLiveMap(context);
  }

  Widget _buildMobileLiveMap(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final point = LatLng(widget.location.latitude, widget.location.longitude);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Mapa vivo de Quito de fondo
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            backgroundColor: const Color(0xFFE7ECE9),
            initialCenter: point,
            initialZoom: 15.5,
            minZoom: 11,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom,
            ),
          ),
          children: [
            osmTileLayer(),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  child: const PulseHalo(
                    color: AppColors.anil,
                    size: 62,
                    child: BrandPin(size: 46),
                  ),
                ),
              ],
            ),
          ],
        ),

        // 2. Barra superior: marca + sector
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: FadeSlideIn(
              offset: const Offset(0, -14),
              duration: const Duration(milliseconds: 340),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Row(
                  children: [
                    FloatingSurface(
                      borderRadius: BorderRadius.circular(8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: const BrandWordmark(size: 16.5),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _LocationGlassPill(
                          sector: widget.location.sector,
                          detecting: widget.detectingLocation,
                          onTap: widget.onDetectLocation,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 4. Hoja inferior flotante con acciones principales en zona del pulgar
        Positioned(
          left: 14,
          right: 14,
          bottom: 96 + bottomInset,
          child: FadeSlideIn(
            offset: const Offset(0, 28),
            delay: const Duration(milliseconds: 70),
            duration: const Duration(milliseconds: 420),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: size.height * 0.62),
              child: FloatingSurface(
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.line,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (widget.error != null) ...[
                          NoticeBanner(
                            message: widget.error!,
                            type: NoticeType.error,
                          ),
                          const SizedBox(height: 12),
                        ],
                        Row(
                          children: [
                            const Flexible(
                              child: StatusTag(
                                label: 'No necesitas cuenta',
                                icon: Icons.bolt_rounded,
                                color: AppColors.leaf,
                                background: AppColors.leafSoft,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '© OSM',
                              style: GoogleFonts.atkinsonHyperlegibleNext(
                                color: AppColors.subtle,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '¿Viste un animal en riesgo?',
                          style: GoogleFonts.overpass(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            letterSpacing: -0.5,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Toma una foto y avisamos a los rescatistas cercanos.',
                          style: GoogleFonts.atkinsonHyperlegibleNext(
                            color: AppColors.muted,
                            fontSize: 13.5,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 14),
                        PrimaryButton(
                          label: widget.uploading
                              ? 'Analizando con IA…'
                              : 'Tomar foto y reportar',
                          icon: Icons.photo_camera_rounded,
                          height: 54,
                          loading: widget.uploading,
                          onPressed: () => _pick(ImageSource.camera),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: widget.uploading
                              ? Padding(
                                  key: const ValueKey('analyzing'),
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      PulseHalo(
                                        color: AppColors.leaf,
                                        size: 18,
                                        child: Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            color: AppColors.leaf,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Analizando la foto con IA…',
                                        style:
                                            GoogleFonts.atkinsonHyperlegibleNext(
                                              color: AppColors.leaf,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(key: ValueKey('idle')),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryButton(
                                label: 'Galería',
                                icon: Icons.photo_library_outlined,
                                height: 46,
                                onPressed: widget.uploading
                                    ? null
                                    : () => _pick(ImageSource.gallery),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SecondaryButton(
                                label: 'Con código',
                                icon: Icons.qr_code_2_rounded,
                                height: 46,
                                onPressed: widget.onTrackCode,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _TipsAccordion(
                          tips: _tips,
                          expanded: _tipsExpanded,
                          onToggle: () =>
                              setState(() => _tipsExpanded = !_tipsExpanded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktop(BuildContext context, bool supportsDrop) {
    final point = LatLng(widget.location.latitude, widget.location.longitude);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.error != null) ...[
          NoticeBanner(message: widget.error!, type: NoticeType.error),
          const SizedBox(height: 16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Columna izquierda: mapa vivo de Quito + consejos alineados
            Expanded(
              flex: 6,
              child: FadeSlideIn(
                offset: const Offset(0, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 360,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppTheme.cardRadius,
                        ),
                        boxShadow: AppColors.cardShadow,
                        border: Border.all(color: AppColors.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              backgroundColor: const Color(0xFFE7ECE9),
                              initialCenter: point,
                              initialZoom: 15.5,
                              minZoom: 11,
                              maxZoom: 18,
                              interactionOptions: const InteractionOptions(
                                flags:
                                    InteractiveFlag.drag |
                                    InteractiveFlag.pinchZoom,
                              ),
                            ),
                            children: [
                              osmTileLayer(),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: point,
                                    width: 72,
                                    height: 72,
                                    alignment: Alignment.center,
                                    child: const PulseHalo(
                                      color: AppColors.anil,
                                      size: 62,
                                      child: BrandPin(size: 48),
                                    ),
                                  ),
                                ],
                              ),
                              osmAttribution(),
                            ],
                          ),
                          Positioned(
                            top: 14,
                            left: 14,
                            right: 14,
                            child: Row(
                              children: [
                                _LocationGlassPill(
                                  sector: widget.location.sector,
                                  detecting: widget.detectingLocation,
                                  onTap: widget.onDetectLocation,
                                ),
                                const Spacer(),
                                FloatingSurface(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: widget.detectingLocation
                                          ? null
                                          : widget.onDetectLocation,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.my_location_rounded,
                                              size: 16,
                                              color: AppColors.ink,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Usar mi ubicación',
                                              style:
                                                  GoogleFonts.atkinsonHyperlegibleNext(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.ink,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Antes de tomar la foto',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          _TipsList(tips: _tips),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 32),

            // Columna derecha: tarjeta de acción con dropzone
            Expanded(
              flex: 5,
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 90),
                offset: const Offset(0, 18),
                child: AppCard(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: StatusTag(
                          label: 'No necesitas cuenta',
                          icon: Icons.bolt_rounded,
                          color: AppColors.leaf,
                          background: AppColors.leafSoft,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '¿Viste un animal en riesgo?',
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(fontSize: 32),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sube una foto y avisamos a los rescatistas cercanos. No necesitas cuenta.',
                        style: GoogleFonts.atkinsonHyperlegibleNext(
                          color: AppColors.muted,
                          fontSize: 15,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _DropZone(
                        enabled: supportsDrop && !widget.uploading,
                        hover: _dragHover,
                        onHover: (v) => setState(() => _dragHover = v),
                        onDrop: _onDrop,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PrimaryButton(
                              label: widget.uploading
                                  ? 'Analizando con IA…'
                                  : 'Tomar foto y reportar',
                              icon: Icons.photo_camera_rounded,
                              height: 56,
                              loading: widget.uploading,
                              onPressed: () => _pick(ImageSource.camera),
                            ),
                            const SizedBox(height: 12),
                            SecondaryButton(
                              label: 'Escoger de la galería',
                              icon: Icons.photo_library_outlined,
                              height: 50,
                              onPressed: widget.uploading
                                  ? null
                                  : () => _pick(ImageSource.gallery),
                            ),
                            if (supportsDrop) ...[
                              const SizedBox(height: 14),
                              Text(
                                'o arrastra aquí una foto JPG o PNG',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.atkinsonHyperlegibleNext(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextButton.icon(
                        onPressed: widget.onTrackCode,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.ink,
                        ),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: Text(
                          'Consultar reporte con código',
                          style: GoogleFonts.atkinsonHyperlegibleNext(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LocationGlassPill extends StatelessWidget {
  const _LocationGlassPill({
    required this.sector,
    required this.detecting,
    required this.onTap,
  });

  final String sector;
  final bool detecting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FloatingSurface(
      borderRadius: BorderRadius.circular(8),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: detecting ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (detecting)
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.leaf,
                    ),
                  )
                else
                  PulseHalo(
                    color: AppColors.leaf,
                    size: 16,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.leaf,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    detecting ? 'Ubicando…' : sector,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.my_location_rounded,
                  size: 14,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipsAccordion extends StatelessWidget {
  const _TipsAccordion({
    required this.tips,
    required this.expanded,
    required this.onToggle,
  });

  final List<String> tips;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    size: 17,
                    color: AppColors.leaf,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Consejos rápidos (${tips.length})',
                      style: GoogleFonts.atkinsonHyperlegibleNext(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: _TipsList(tips: tips),
            ),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
          ),
        ],
      ),
    );
  }
}

class _TipsList extends StatelessWidget {
  const _TipsList({required this.tips});

  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < tips.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == tips.length - 1 ? 0 : 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.leafSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: GoogleFonts.overpass(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: AppColors.leaf,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tips[i],
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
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
        radius: 24,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: hover
              ? AppColors.leafSoft.withValues(alpha: 0.45)
              : AppColors.field,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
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
      ..strokeWidth = 1.6;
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
