import '../../../../core/domain/validators.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class UpdateEmailParams {
  const UpdateEmailParams({required this.email, this.currentEmail});

  final String email;
  final String? currentEmail;
}

/// RF01: valida el nuevo correo y solicita el cambio en Supabase Auth.
class UpdateEmail implements UseCase<String, UpdateEmailParams> {
  const UpdateEmail(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<String>> call(UpdateEmailParams params) async {
    final normalized = params.email.trim().toLowerCase();
    if (!emailPattern.hasMatch(normalized)) {
      return const Err(ValidationFailure('Ingresa un correo válido.'));
    }
    final current = params.currentEmail?.trim().toLowerCase();
    if (current != null && normalized == current) {
      return const Err(
        ValidationFailure('El nuevo correo debe ser distinto al actual.'),
      );
    }
    return _repository.updateEmail(normalized);
  }
}
