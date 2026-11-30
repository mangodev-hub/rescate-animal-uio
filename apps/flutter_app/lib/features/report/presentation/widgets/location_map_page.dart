import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/map_widgets.dart';
import '../../../../core/result/result.dart';

/// Resuelve el sector de un punto (caso de uso ResolveSector).
typedef SectorResolver = Future<String> Function(LatLng point);

/// Obtiene la posición GPS (caso de uso DetectCurrentLocation).
typedef DeviceLocator = Future<Result<LatLng>> Function();

class MapSelection {
  const MapSelection(this.point, this.sector);
  final LatLng point;
  final String sector;
}

/// RF04: abre el visor a pantalla completa en móvil o como modal centrado en escritorio.
Future<MapSelection?> showLocationMap(
  BuildContext context, {
  required LatLng initial,
  required String initialSector,
  required SectorResolver resolveSector,
  required DeviceLocator locate,
}) {
  final page = LocationMapPage(
    initial: initial,
    initialSector: initialSector,
    resolveSector: resolveSector,
    locate: locate,
  );
  final isWide = MediaQuery.sizeOf(context).width >= 760;
  if (isWide) {
    return showDialog<MapSelection>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
          child: page,
        ),
      ),
    );
  }
  return Navigator.of(context, rootNavigator: true).push<MapSelection>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => page),
  );
}

class LocationMapPage extends StatefulWidget {
  const LocationMapPage({
    super.key,
    required this.initial,
    required this.initialSector,
    required this.resolveSector,
    required this.locate,
  });

  final LatLng initial;
  final String initialSector;
  final SectorResolver resolveSector;
  final DeviceLocator locate;

  @override
  State<LocationMapPage> createState() => _LocationMapPageState();
}

class _LocationMapPageState extends State<LocationMapPage> {
  final _map = MapController();
  late LatLng _point = widget.initial;
  late String _sector = widget.initialSector;
  bool _resolving = false;
  bool _dragging = false;
  bool _locating = false;
  Timer? _debounce;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _moveTo(LatLng point) {
    setState(() => _point = point);
    _scheduleSector();
  }

  /// Actualiza el sector en tiempo real con debounce de 400 ms (CA03).
  void _scheduleSector() {
    _debounce?.cancel();
    setState(() => _resolving = true);
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final id = ++_requestId;
      final sector = await widget.resolveSector(_point);
      if (!mounted || id != _requestId) return;
      setState(() {
        _sector = sector;
        _resolving = false;
      });
    });
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final result = await widget.locate();
    if (!mounted) return;
    setState(() => _locating = false);
    switch (result) {
      case Ok(value: final point):
        _map.move(point, 17);
        _moveTo(point);
      case Err(:final failure):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  void _onPinMove(PointerMoveEvent event) {
    final camera = _map.camera;
    final current = camera.latLngToScreenOffset(_point);
    setState(() => _point = camera.screenOffsetToLatLng(current + event.delta));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: widget.initial,
                initialZoom: 16,
                minZoom: 10,
                onTap: (_, latLng) => _moveTo(latLng),
                interactionOptions: InteractionOptions(
                  flags: _dragging
                      ? InteractiveFlag.none
                      : InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                osmTileLayer(),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _point,
                      width: 60,
                      height: 60,
                      alignment: Alignment.topCenter,
                      child: MouseRegion(
                        cursor: _dragging
                            ? SystemMouseCursors.grabbing
                            : SystemMouseCursors.grab,
                        child: Listener(
                          onPointerDown: (_) =>
                              setState(() => _dragging = true),
                          onPointerMove: _onPinMove,
                          onPointerUp: (_) {
                            setState(() => _dragging = false);
                            _scheduleSector();
                          },
                          onPointerCancel: (_) =>
                              setState(() => _dragging = false),
                          child: BrandPin(lifted: _dragging, size: 60),
                        ),
                      ),
                    ),
                  ],
                ),
                osmAttribution(),
              ],
            ),
          ),

          // Barra superior
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    _RoundButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Cerrar',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.touch_app_rounded,
                              size: 18,
                              color: AppColors.leaf,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Toca el mapa o mueve el pin',
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.geist(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Panel inferior
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _RoundButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Usar mi ubicación',
                      loading: _locating,
                      onTap: _useMyLocation,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: AppColors.liftShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'SECTOR APROXIMADO',
                            style: GoogleFonts.geist(
                              fontSize: 11.5,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.place_rounded,
                                color: AppColors.forest,
                                size: 22,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [...previous, ?current],
                                  ),
                                  child: Text(
                                    _resolving ? 'Calculando sector…' : _sector,
                                    key: ValueKey('$_resolving$_sector'),
                                    style: textTheme.titleMedium?.copyWith(
                                      color: _resolving
                                          ? AppColors.muted
                                          : AppColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatCoords(_point.latitude, _point.longitude),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          GradientButton(
                            label: 'Confirmar ubicación',
                            icon: Icons.check_rounded,
                            onPressed: _resolving || _dragging
                                ? null
                                : () =>
                                      Navigator.of(context)
                                          .pop(MapSelection(_point, _sector)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: loading ? null : onTap,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : Icon(icon, color: AppColors.forestDeep),
            ),
          ),
        ),
      ),
    );
  }
}
