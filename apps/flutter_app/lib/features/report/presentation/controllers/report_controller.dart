import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/domain/report_enums.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/entities.dart';
import '../../domain/usecases/analyze_report_photo.dart';
import '../../domain/usecases/detect_current_location.dart';
import '../../domain/usecases/find_possible_duplicates.dart';
import '../../domain/usecases/resolve_sector.dart';
import '../../domain/usecases/submit_report.dart';

enum ReportStep { photo, details, done }

/// Estado del flujo guiado de reporte: foto → detalles → confirmación.
/// Vive a nivel de app para no perder el avance al cambiar de pestaña.
///
/// Control de peticiones repetidas:
///  * Si se elige otra foto mientras la anterior sube, solo cuenta la última
///    (la respuesta vieja se descarta).
///  * «Enviar» y la búsqueda de duplicados ignoran toques mientras hay un envío
///    en curso; además el backend devuelve el mismo reporte si llega dos veces.
class ReportController extends ChangeNotifier {
  ReportController({
    required this._analyzePhoto,
    required this._detectCurrentLocation,
    required this._resolveSector,
    required this._findPossibleDuplicates,
    required this._submitReport,
  });

  final AnalyzeReportPhoto _analyzePhoto;
  final DetectCurrentLocation _detectCurrentLocation;
  final ResolveSector _resolveSector;
  final FindPossibleDuplicates _findPossibleDuplicates;
  final SubmitReport _submitReport;

  ReportStep step = ReportStep.photo;
  bool uploading = false;
  bool submitting = false;
  String? error;

  PhotoAnalysis? photo;
  bool continuedAnyway = false;

  LocationData location = LocationData.quitoDefault;
  bool detectingLocation = false;
  String? locationError;

  Severity? severity;
  bool severityMissing = false;
  final Set<AnimalCondition> conditions = {};
  String description = '';

  CreatedReport? created;

  /// Número de la última foto elegida: las respuestas de fotos anteriores se ignoran.
  int _photoTicket = 0;

  /// Paso 1 (RF02 + RF03). Devuelve el análisis para que la vista muestre la
  /// advertencia «Foto no válida» si la IA no detectó un animal.
  Future<PhotoAnalysis?> processPhoto(Uint8List bytes) async {
    final ticket = ++_photoTicket;
    error = null;
    uploading = true;
    notifyListeners();

    final result = await _analyzePhoto(bytes);
    // Llegó otra foto mientras esta subía (o se reinició el flujo): se descarta.
    if (ticket != _photoTicket) return null;
    uploading = false;
    switch (result) {
      case Err(:final failure):
        error = failure.message;
        notifyListeners();
        return null;
      case Ok(value: final analysis):
        photo = analysis;
        if (analysis.isAnimalDetected) {
          continuedAnyway = false;
          _goToDetails();
        }
        notifyListeners();
        return analysis;
    }
  }

  /// RF03: «Continuar de todos modos» → el reporte quedará POR_VERIFICAR.
  void continueAnyway() {
    continuedAnyway = true;
    _goToDetails();
    notifyListeners();
  }

  /// «Cambiar foto»: vuelve al paso 1 conservando lo ya llenado.
  void changePhoto() {
    if (submitting) return;
    _photoTicket++;
    uploading = false;
    photo = null;
    continuedAnyway = false;
    step = ReportStep.photo;
    error = null;
    notifyListeners();
  }

  void _goToDetails() {
    step = ReportStep.details;
    if (location.source == LocationSource.referencial) detectLocation();
  }

  /// RF04: detección automática con GPS y sector aproximado.
  Future<void> detectLocation() async {
    detectingLocation = true;
    locationError = null;
    notifyListeners();

    final result = await _detectCurrentLocation(const NoParams());
    detectingLocation = false;
    result.fold(
      (failure) => locationError = failure.message,
      (value) => location = value,
    );
    notifyListeners();
  }

  /// Para el visor de mapa: posición GPS actual.
  Future<Result<LatLng>> locateDevice() async {
    final result = await _detectCurrentLocation(const NoParams());
    return result.fold(
      Err.new,
      (value) => Ok(LatLng(value.latitude, value.longitude)),
    );
  }

  /// Para el visor de mapa: sector del punto donde está el pin.
  Future<String> resolveSector(LatLng point) async =>
      (await _resolveSector(GeoPoint(point.latitude, point.longitude)))
          .valueOrNull ??
      '';

  void confirmMapLocation(LatLng point, String sector) {
    location = LocationData(
      latitude: point.latitude,
      longitude: point.longitude,
      sector: sector,
      source: LocationSource.confirmada,
    );
    locationError = null;
    notifyListeners();
  }

  void setSeverity(Severity value) {
    severity = value;
    severityMissing = false;
    notifyListeners();
  }

  void toggleCondition(AnimalCondition condition) {
    if (!conditions.remove(condition)) conditions.add(condition);
    notifyListeners();
  }

  /// RF05: valida la gravedad en pantalla antes de seguir.
  bool validateDetails() {
    if (severity == null) {
      severityMissing = true;
      error = SubmitReport.missingSeverityMessage;
      notifyListeners();
      return false;
    }
    error = null;
    return true;
  }

  /// RF06: busca reportes cercanos y recientes. Un fallo no bloquea el envío.
  Future<List<DuplicateCandidate>> findDuplicates() async {
    if (submitting) return const [];
    submitting = true;
    notifyListeners();
    final result = await _findPossibleDuplicates(
      FindDuplicatesParams(point: location.point, description: description),
    );
    submitting = false;
    notifyListeners();
    return result.valueOrNull ?? const [];
  }

  /// RF07: crea el reporte (opcionalmente asociado a un caso existente).
  Future<bool> submit({String? parentReportId}) async {
    final currentPhoto = photo;
    if (currentPhoto == null || submitting || uploading) return false;

    submitting = true;
    error = null;
    notifyListeners();

    final result = await _submitReport(
      ReportDraft(
        photo: currentPhoto,
        continuedAnyway: continuedAnyway,
        location: location,
        severity: severity,
        conditions: {...conditions},
        description: description.trim().isEmpty ? null : description.trim(),
        parentReportId: parentReportId,
      ),
    );
    submitting = false;
    final ok = result.fold(
      (failure) {
        error = failure.message;
        return false;
      },
      (value) {
        created = value;
        step = ReportStep.done;
        return true;
      },
    );
    notifyListeners();
    return ok;
  }

  /// «Hacer otro reporte».
  void reset() {
    _photoTicket++;
    step = ReportStep.photo;
    uploading = false;
    submitting = false;
    error = null;
    photo = null;
    continuedAnyway = false;
    location = LocationData.quitoDefault;
    locationError = null;
    severity = null;
    severityMissing = false;
    conditions.clear();
    description = '';
    created = null;
    notifyListeners();
  }
}
