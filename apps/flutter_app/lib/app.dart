import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import 'features/admin/presentation/controllers/admin_controller.dart';
import 'features/admin/presentation/pages/admin_page.dart';
import 'features/auth/presentation/controllers/session_controller.dart';
import 'features/cases/presentation/controllers/cases_controller.dart';
import 'features/cases/presentation/pages/cases_page.dart';
import 'features/report/presentation/controllers/report_controller.dart';
import 'features/tracking/domain/usecases/get_case_status.dart';

/// Raíz de la UI: expone a los widgets solo controladores y casos de uso.
class HuellasApp extends StatefulWidget {
  const HuellasApp({super.key});

  @override
  State<HuellasApp> createState() => _HuellasAppState();
}

class _HuellasAppState extends State<HuellasApp> {
  late final _router = buildRouter(sl<SessionController>());

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: sl<SessionController>()),
        // El flujo de reporte vive a nivel de app para no perder el avance entre pestañas.
        ChangeNotifierProvider(create: (_) => sl<ReportController>()),
        Provider.value(value: sl<GetCaseStatus>()),
        Provider<AdminControllerFactory>.value(
          value: () => sl<AdminController>(),
        ),
        Provider<CasesControllerFactory>.value(
          value: ({required bool rescuerPanel}) =>
              sl<CasesController>(param1: rescuerPanel),
        ),
      ],
      child: MaterialApp.router(
        title: 'Huellas UIO: rescate animal en Quito',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
        locale: const Locale('es', 'EC'),
        supportedLocales: const [Locale('es', 'EC'), Locale('es')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
