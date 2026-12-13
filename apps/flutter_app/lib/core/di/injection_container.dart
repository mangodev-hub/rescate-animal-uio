import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/admin/data/datasources/admin_remote_data_source.dart';
import '../../features/admin/data/repositories/admin_repository_impl.dart';
import '../../features/admin/domain/repositories/admin_repository.dart';
import '../../features/admin/domain/usecases/get_managed_accounts.dart';
import '../../features/admin/domain/usecases/get_operational_metrics.dart';
import '../../features/admin/domain/usecases/get_system_config.dart';
import '../../features/admin/domain/usecases/revoke_verification.dart';
import '../../features/admin/domain/usecases/update_account_role.dart';
import '../../features/admin/domain/usecases/update_system_config.dart';
import '../../features/admin/domain/usecases/verify_account.dart';
import '../../features/admin/presentation/controllers/admin_controller.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/datasources/supabase_auth_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/delete_account.dart';
import '../../features/auth/domain/usecases/login_user.dart';
import '../../features/auth/domain/usecases/logout_user.dart';
import '../../features/auth/domain/usecases/refresh_session.dart';
import '../../features/auth/domain/usecases/register_user.dart';
import '../../features/auth/domain/usecases/request_password_reset.dart';
import '../../features/auth/domain/usecases/resend_confirmation_email.dart';
import '../../features/auth/domain/usecases/reset_password.dart';
import '../../features/auth/domain/usecases/restore_session.dart';
import '../../features/auth/domain/usecases/social_login.dart';
import '../../features/auth/domain/usecases/update_email.dart';
import '../../features/auth/domain/usecases/watch_auth_events.dart';
import '../../features/auth/presentation/controllers/session_controller.dart';
import '../../features/cases/data/datasources/cases_remote_data_source.dart';
import '../../features/cases/data/repositories/cases_repository_impl.dart';
import '../../features/cases/domain/repositories/cases_repository.dart';
import '../../features/cases/domain/usecases/add_case_note.dart';
import '../../features/cases/domain/usecases/assign_case.dart';
import '../../features/cases/domain/usecases/discard_report.dart';
import '../../features/cases/domain/usecases/dismiss_duplicate_pair.dart';
import '../../features/cases/domain/usecases/get_duplicate_pairs.dart';
import '../../features/cases/domain/usecases/get_my_reports.dart';
import '../../features/cases/domain/usecases/get_rescuer_reports.dart';
import '../../features/cases/domain/usecases/merge_duplicate_reports.dart';
import '../../features/cases/domain/usecases/update_case_status.dart';
import '../../features/cases/presentation/controllers/cases_controller.dart';
import '../../features/report/data/datasources/location_data_sources.dart';
import '../../features/report/data/datasources/report_remote_data_source.dart';
import '../../features/report/data/repositories/location_repository_impl.dart';
import '../../features/report/data/repositories/report_repository_impl.dart';
import '../../features/report/domain/repositories/location_repository.dart';
import '../../features/report/domain/repositories/report_repository.dart';
import '../../features/report/domain/usecases/analyze_report_photo.dart';
import '../../features/report/domain/usecases/detect_current_location.dart';
import '../../features/report/domain/usecases/find_possible_duplicates.dart';
import '../../features/report/domain/usecases/resolve_sector.dart';
import '../../features/report/domain/usecases/submit_report.dart';
import '../../features/report/presentation/controllers/report_controller.dart';
import '../../features/tracking/data/datasources/tracking_remote_data_source.dart';
import '../../features/tracking/data/repositories/tracking_repository_impl.dart';
import '../../features/tracking/domain/repositories/tracking_repository.dart';
import '../../features/tracking/domain/usecases/get_case_status.dart';
import '../config/app_config.dart';
import '../network/access_token_provider.dart';
import '../network/api_client.dart';

/// Contenedor de dependencias (composition root). Es el único lugar que conoce
/// las implementaciones concretas; el resto depende de abstracciones.
final sl = GetIt.instance;

Future<void> initDependencies() async {
  // Externos
  sl.registerSingletonAsync<SharedPreferences>(SharedPreferences.getInstance);
  await sl.isReady<SharedPreferences>();

  // Supabase: Auth (sesiones normales y anónimas). Procesa también los enlaces
  // de los correos (confirmación y recuperación) y el regreso de Google/Facebook.
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
    authOptions: const FlutterAuthClientOptions(
      // Los enlaces del correo funcionan aunque se abran en otro dispositivo.
      authFlowType: AuthFlowType.implicit,
    ),
  );
  sl
    ..registerSingleton<GoTrueClient>(Supabase.instance.client.auth)
    ..registerLazySingleton(() => SupabaseAuthDataSource(sl()))
    ..registerLazySingleton<AccessTokenProvider>(
      () => sl<SupabaseAuthDataSource>(),
    )
    ..registerLazySingleton(ApiClient.new);

  // ── Auth (RF01)
  sl
    ..registerLazySingleton(() => AuthRemoteDataSource(sl()))
    ..registerLazySingleton(() => AuthLocalDataSource(sl()))
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(sl(), sl(), sl()),
    )
    ..registerLazySingleton(() => LoginUser(sl()))
    ..registerLazySingleton(() => RegisterUser(sl()))
    ..registerLazySingleton(() => SocialLogin(sl()))
    ..registerLazySingleton(() => RequestPasswordReset(sl()))
    ..registerLazySingleton(() => ResendConfirmationEmail(sl()))
    ..registerLazySingleton(() => ResetPassword(sl()))
    ..registerLazySingleton(() => UpdateEmail(sl()))
    ..registerLazySingleton(() => DeleteAccount(sl()))
    ..registerLazySingleton(() => WatchAuthEvents(sl()))
    ..registerLazySingleton(() => RestoreSession(sl()))
    ..registerLazySingleton(() => LogoutUser(sl()))
    ..registerLazySingleton(() => RefreshSession(sl()))
    ..registerLazySingleton(
      () => SessionController(
        loginUser: sl(),
        registerUser: sl(),
        socialLogin: sl(),
        requestPasswordReset: sl(),
        resendConfirmationEmail: sl(),
        restoreSession: sl(),
        logoutUser: sl(),
        refreshSession: sl(),
        resetPassword: sl(),
        updateEmail: sl(),
        deleteAccount: sl(),
        watchAuthEvents: sl(),
      ),
    );

  // ── Reporte (RF02–RF07)
  sl
    ..registerLazySingleton(() => ReportRemoteDataSource(sl()))
    ..registerLazySingleton(() => const DeviceLocationDataSource())
    ..registerLazySingleton(() => GeocodingRemoteDataSource(sl()))
    ..registerLazySingleton<ReportRepository>(
      () => ReportRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<LocationRepository>(
      () => LocationRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton(() => AnalyzeReportPhoto(sl()))
    ..registerLazySingleton(() => DetectCurrentLocation(sl()))
    ..registerLazySingleton(() => ResolveSector(sl()))
    ..registerLazySingleton(() => FindPossibleDuplicates(sl()))
    ..registerLazySingleton(() => SubmitReport(sl()))
    ..registerFactory(
      () => ReportController(
        analyzePhoto: sl(),
        detectCurrentLocation: sl(),
        resolveSector: sl(),
        findPossibleDuplicates: sl(),
        submitReport: sl(),
      ),
    );

  // ── Seguimiento (RF08)
  sl
    ..registerLazySingleton(() => TrackingRemoteDataSource(sl()))
    ..registerLazySingleton<TrackingRepository>(
      () => TrackingRepositoryImpl(sl()),
    )
    ..registerLazySingleton(() => GetCaseStatus(sl()));

  // ── Casos y panel de rescate
  sl
    ..registerLazySingleton(() => CasesRemoteDataSource(sl()))
    ..registerLazySingleton<CasesRepository>(() => CasesRepositoryImpl(sl()))
    ..registerLazySingleton(() => GetMyReports(sl()))
    ..registerLazySingleton(() => GetRescuerReports(sl()))
    ..registerLazySingleton(() => AssignCase(sl()))
    ..registerLazySingleton(() => AddCaseNote(sl()))
    ..registerLazySingleton(() => DiscardReport(sl()))
    ..registerLazySingleton(() => UpdateCaseStatus(sl()))
    ..registerLazySingleton(() => GetDuplicatePairs(sl()))
    ..registerLazySingleton(() => MergeDuplicateReports(sl()))
    ..registerLazySingleton(() => DismissDuplicatePair(sl()))
    ..registerFactoryParam<CasesController, bool, void>(
      (rescuerPanel, _) => CasesController(
        rescuerPanel: rescuerPanel,
        getMyReports: sl(),
        getRescuerReports: sl(),
        assignCase: sl(),
        addCaseNote: sl(),
        discardReport: sl(),
        updateCaseStatus: sl(),
        getDuplicatePairs: sl(),
        mergeDuplicateReports: sl(),
        dismissDuplicatePair: sl(),
        detectCurrentLocation: sl(),
      ),
    );

  // ── Administración de cuentas y operación (RF01 / HU12 / HU13, solo ADMIN)
  sl
    ..registerLazySingleton(() => AdminRemoteDataSource(sl()))
    ..registerLazySingleton<AdminRepository>(() => AdminRepositoryImpl(sl()))
    ..registerLazySingleton(() => GetManagedAccounts(sl()))
    ..registerLazySingleton(() => VerifyAccount(sl()))
    ..registerLazySingleton(() => RevokeVerification(sl()))
    ..registerLazySingleton(() => UpdateAccountRole(sl()))
    ..registerLazySingleton(() => GetOperationalMetrics(sl()))
    ..registerLazySingleton(() => GetSystemConfig(sl()))
    ..registerLazySingleton(() => UpdateSystemConfig(sl()))
    ..registerFactory(
      () => AdminController(
        getManagedAccounts: sl(),
        verifyAccount: sl(),
        revokeVerification: sl(),
        updateAccountRole: sl(),
        getOperationalMetrics: sl(),
        getSystemConfig: sl(),
        updateSystemConfig: sl(),
      ),
    );

  // El cliente HTTP adjunta el access token vigente de Supabase (normal o anónimo).
  sl<ApiClient>().tokenProvider = sl<AccessTokenProvider>();
  await sl<SessionController>().restore();
}
