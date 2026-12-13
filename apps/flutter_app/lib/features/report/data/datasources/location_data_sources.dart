import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/report_location.dart';

/// GPS del dispositivo (API de Geolocalización en web; servicios nativos en móvil).
class DeviceLocationDataSource {
  const DeviceLocationDataSource();

  Future<GeoPoint> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const DeviceLocationException(
        'Activa la ubicación (GPS) de tu dispositivo.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw _denied;
    }
    try {
      // Primero alta precisión (GPS en el teléfono)…
      return await _read(LocationAccuracy.high, const Duration(seconds: 10));
    } on PermissionDeniedException {
      throw _denied;
    } catch (error) {
      debugPrint('Ubicación (alta precisión) falló: $error');
    }
    try {
      // …y si falla (computadoras sin GPS, interiores), precisión normal
      // aceptando una posición reciente del navegador.
      return await _read(
        LocationAccuracy.medium,
        const Duration(seconds: 15),
        maximumAge: const Duration(minutes: 5),
      );
    } on PermissionDeniedException {
      throw _denied;
    } on TimeoutException catch (error) {
      debugPrint('Ubicación (precisión normal) falló: $error');
      throw const DeviceLocationException(
        'La ubicación tardó demasiado en responder. Intenta de nuevo o ajústala en el mapa.',
      );
    } catch (error) {
      debugPrint('Ubicación (precisión normal) falló: $error');
      throw const DeviceLocationException(
        'Tu dispositivo no pudo determinar la ubicación (en computadoras suele '
        'requerir Wi-Fi activo). Ajústala en el mapa.',
      );
    }
  }

  static const _denied = DeviceLocationException(
    'Permiso de ubicación denegado. Actívalo desde el candado de la barra de '
    'direcciones o ajústala manualmente en el mapa.',
  );

  Future<GeoPoint> _read(
    LocationAccuracy accuracy,
    Duration timeLimit, {
    Duration? maximumAge,
  }) async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: kIsWeb
          ? WebSettings(
              accuracy: accuracy,
              timeLimit: timeLimit,
              maximumAge: maximumAge ?? Duration.zero,
            )
          : LocationSettings(accuracy: accuracy, timeLimit: timeLimit),
    );
    return GeoPoint(position.latitude, position.longitude);
  }
}

/// `GET /api/v1/location/reverse-geocode` (GeocodingPort → Nominatim en el backend).
class GeocodingRemoteDataSource {
  const GeocodingRemoteDataSource(this._api);
  final ApiClient _api;

  Future<String?> reverseGeocode(GeoPoint point) async {
    final data = await _api.get(
      '/api/v1/location/reverse-geocode',
      query: {'lat': '${point.latitude}', 'lng': '${point.longitude}'},
      auth: false,
    );
    final sector = data['sector'] as String?;
    return (sector == null || sector.isEmpty) ? null : sector;
  }
}
