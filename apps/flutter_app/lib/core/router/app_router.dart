import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/pages/admin_page.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/controllers/session_controller.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/cases/presentation/pages/cases_page.dart';
import '../../features/report/presentation/pages/report_page.dart';
import '../../features/shell/presentation/pages/app_shell.dart';
import '../../features/tracking/presentation/pages/tracking_page.dart';

/// Rutas públicas compartibles:
///   /                       Reportar (RF02–RF07)
///   /seguimiento/:codigo    Estado del caso (RF08, enlace de WhatsApp)
///   /casos                  Mis casos / Panel de rescate
///   /cuenta                 Inicio de sesión y registro (RF01)
///   /admin                  Verificación de cuentas (privada: solo rol ADMIN, fuera del menú)
///   /restablecer            Nueva contraseña (enlace del correo de recuperación de Supabase)
GoRouter buildRouter(SessionController session) => GoRouter(
  initialLocation: '/',
  refreshListenable: session,
  redirect: (context, state) {
    final isAdmin =
        session.user?.role == UserRole.admin && session.user!.isActive;
    if (state.matchedLocation == '/admin' && !isAdmin) return '/cuenta';
    // RF01: se abrió el enlace de recuperación de contraseña.
    if (session.recoveryRequested && state.matchedLocation != '/restablecer') {
      return '/restablecer';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/admin', builder: (_, _) => const AdminPage()),
    // RF01: enlace del correo de recuperación de contraseña.
    GoRoute(
      path: '/restablecer',
      builder: (_, _) => const ResetPasswordPage(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              pageBuilder: (_, _) =>
                  const NoTransitionPage(child: ReportPage()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/seguimiento',
              pageBuilder: (_, _) =>
                  const NoTransitionPage(child: TrackingPage()),
              routes: [
                GoRoute(
                  path: ':code',
                  pageBuilder: (_, state) {
                    final code = state.pathParameters['code'];
                    return NoTransitionPage(
                      key: ValueKey('track-$code'),
                      child: TrackingPage(
                        key: ValueKey(code),
                        initialCode: code,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/casos',
              pageBuilder: (_, _) => const NoTransitionPage(child: CasesPage()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/cuenta',
              pageBuilder: (_, _) => const NoTransitionPage(child: AuthPage()),
            ),
          ],
        ),
      ],
    ),
  ],
);
