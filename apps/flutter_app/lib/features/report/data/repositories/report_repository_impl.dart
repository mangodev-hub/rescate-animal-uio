import 'dart:typed_data';

import '../../../../core/network/access_token_provider.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/report_repository.dart';
import '../datasources/report_remote_data_source.dart';

class ReportRepositoryImpl implements ReportRepository {
  const ReportRepositoryImpl(this._remote, this._session);
  final ReportRemoteDataSource _remote;

  /// RF02: quien reporta sin cuenta recibe una sesión anónima de Supabase, así
  /// el backend sabe quién subió cada foto y puede limitar por persona.
  final AccessTokenProvider _session;

  @override
  Future<Result<PhotoAnalysis>> analyzePhoto(
    Uint8List bytes,
    String mimeType,
  ) => guard(() async {
    await _session.ensureSession();
    return _remote.uploadPhoto(bytes, mimeType);
  });

  @override
  Future<Result<List<DuplicateCandidate>>> findDuplicates(
    GeoPoint point,
    String? description,
  ) => guard(() => _remote.checkDuplicates(point, description));

  @override
  Future<Result<CreatedReport>> submit(ReportDraft draft) => guard(() async {
    await _session.ensureSession();
    return _remote.createReport(draft);
  });
}
