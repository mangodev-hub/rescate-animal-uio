import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Capa base de OpenStreetMap (equivalente Flutter de Leaflet + OSM).
TileLayer osmTileLayer() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'ec.edu.epn.huellas.huellas_uio',
  maxZoom: 19,
);

Widget osmAttribution() => RichAttributionWidget(
  alignment: AttributionAlignment.bottomLeft,
  attributions: [
    TextSourceAttribution(
      'OpenStreetMap contributors',
      onTap: () => launchUrl(Uri.parse('https://openstreetmap.org/copyright')),
    ),
  ],
);

/// Pin de marca: gota verde con huella.
class BrandPin extends StatelessWidget {
  const BrandPin({super.key, this.lifted = false, this.size = 52});

  final bool lifted;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      duration: const Duration(milliseconds: 150),
      scale: lifted ? 1.15 : 1,
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Icon(
              Icons.location_on_rounded,
              size: size,
              color: AppColors.primary,
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: lifted ? 14 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(top: size * 0.16),
              child: Icon(
                Icons.pets_rounded,
                size: size * 0.34,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mapa de solo lectura con el punto del caso (RF08).
class CaseMapPreview extends StatelessWidget {
  const CaseMapPreview({super.key, required this.point, this.height = 210});

  final LatLng point;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: point,
            initialZoom: 16,
            interactionOptions: const InteractionOptions(
              flags:
                  InteractiveFlag.pinchZoom |
                  InteractiveFlag.doubleTapZoom |
                  InteractiveFlag.drag,
            ),
          ),
          children: [
            osmTileLayer(),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 46,
                  height: 46,
                  alignment: Alignment.topCenter,
                  child: const BrandPin(size: 46),
                ),
              ],
            ),
            osmAttribution(),
          ],
        ),
      ),
    );
  }
}
