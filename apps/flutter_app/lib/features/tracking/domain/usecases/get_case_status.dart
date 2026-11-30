import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/tracking_info.dart';
import '../repositories/tracking_repository.dart';

/// RF08: consulta el avance de un caso con su código de seguimiento (sin sesión).
class GetCaseStatus implements UseCase<TrackingInfo, String> {
  const GetCaseStatus(this._repository);
  final TrackingRepository _repository;

  static final _pattern = RegExp(r'^[A-Z0-9]{8,10}$');

  /// Normaliza lo que escribe el usuario: mayúsculas, sin espacios ni guiones.
  static String normalize(String raw) =>
      raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  /// Mensaje de error si el código no tiene formato válido, o `null`.
  static String? validate(String code) => _pattern.hasMatch(code)
      ? null
      : 'El código tiene entre 8 y 10 letras o números.';

  @override
  Future<Result<TrackingInfo>> call(String rawCode) async {
    final code = normalize(rawCode);
    final error = validate(code);
    if (error != null) return Err(ValidationFailure(error));
    return _repository.getByCode(code);
  }
}
