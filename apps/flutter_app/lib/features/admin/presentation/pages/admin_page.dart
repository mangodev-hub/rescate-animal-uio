import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/user_role_ui.dart';
import '../../domain/entities/managed_account.dart';
import '../controllers/admin_controller.dart';

/// Crea el controlador del panel (inyectado desde el contenedor de dependencias).
typedef AdminControllerFactory = AdminController Function();

extension on AccountFilter {
  String get label => switch (this) {
    AccountFilter.pendientes => 'Pendientes',
    AccountFilter.verificadas => 'Verificadas',
    AccountFilter.todas => 'Todas',
  };
}

/// RF01: panel privado del administrador para verificar rescatistas y fundaciones.
/// Ruta `/admin`, fuera de la navegación; solo accesible con rol ADMIN.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late final AdminController _controller =
      context.read<AdminControllerFactory>()()..addListener(_onChange);

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChange)
      ..dispose();
    super.dispose();
  }

  Future<void> _confirmAndRun(
    ManagedAccount account, {
    required bool verify,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          verify
              ? '¿Verificar a ${account.name}?'
              : '¿Retirar la verificación?',
        ),
        content: Text(
          verify
              ? 'Podrá acceder al panel de rescate, revisar reportes y actualizar el estado de los casos.'
              : '${account.name} volverá a estado pendiente y perderá el acceso al panel de rescate.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: verify ? AppColors.primary : AppColors.brick,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(verify ? 'Verificar' : 'Retirar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final result = verify
        ? await _controller.verify(account)
        : await _controller.revoke(account);
    messenger.showSnackBar(
      SnackBar(content: Text(result.fold((f) => f.message, (m) => m))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final pendingCount = c.filter == AccountFilter.pendientes && !c.loading
        ? c.accounts.length
        : null;

    return Scaffold(
      body: SoftBlobBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.leaf,
            onRefresh: c.load,
            child: ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 40),
              children: [
                ResponsiveCenter(
                  maxWidth: 920,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'Volver a mi cuenta',
                            onPressed: () => context.go('/cuenta'),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surface,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 10),
                          const StatusPill(
                            label: 'Solo administrador',
                            icon: Icons.admin_panel_settings_rounded,
                            color: AppColors.terracottaDeep,
                            background: AppColors.warm,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Verificación de cuentas',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pendingCount == null
                            ? 'Rescatistas y fundaciones registrados en la plataforma.'
                            : pendingCount == 0
                            ? 'No hay cuentas esperando verificación.'
                            : '$pendingCount ${pendingCount == 1 ? 'cuenta espera' : 'cuentas esperan'} tu revisión. '
                                  'Verifica sus datos antes de habilitar el panel de rescate.',
                        style: GoogleFonts.geist(
                          color: AppColors.muted,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in AccountFilter.values)
                            SelectablePill(
                              label: f.label,
                              selected: f == c.filter,
                              onTap: () => c.changeFilter(f),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (c.loading)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (c.failure != null)
                        NoticeBanner(
                          type: NoticeType.error,
                          title: c.failure is ForbiddenFailure
                              ? 'Acceso restringido (403)'
                              : null,
                          message: c.failure!.message,
                        )
                      else if (c.accounts.isEmpty)
                        const _EmptyAccounts()
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoColumns = constraints.maxWidth >= 760;
                            final width = twoColumns
                                ? (constraints.maxWidth - 14) / 2
                                : constraints.maxWidth;
                            return Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              children: [
                                for (final account in c.accounts)
                                  SizedBox(
                                    width: width,
                                    child: _AccountCard(
                                      account: account,
                                      busy: c.busyId == account.id,
                                      onVerify: () =>
                                          _confirmAndRun(account, verify: true),
                                      onRevoke: () => _confirmAndRun(
                                        account,
                                        verify: false,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.busy,
    required this.onVerify,
    required this.onRevoke,
  });

  final ManagedAccount account;
  final bool busy;
  final VoidCallback onVerify;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final initials = account.name.trim().isEmpty
        ? '?'
        : account.name
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((p) => p[0].toUpperCase())
              .join();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: account.isVerified
                    ? AppColors.forestSoft
                    : AppColors.warm,
                child: Text(
                  initials,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    color: account.isVerified
                        ? AppColors.forestDeep
                        : AppColors.terracottaDeep,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.email,
                      style: GoogleFonts.geist(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusPill(
                          label: account.role.label,
                          icon: account.role == UserRole.fundacion
                              ? Icons.home_work_rounded
                              : Icons.health_and_safety_rounded,
                          color: AppColors.forestDeep,
                          background: AppColors.forestTint,
                        ),
                        account.isVerified
                            ? const StatusPill(
                                label: 'Verificada',
                                icon: Icons.verified_rounded,
                                color: AppColors.forestDeep,
                                background: AppColors.forestSoft,
                              )
                            : const StatusPill(
                                label: 'Pendiente',
                                icon: Icons.hourglass_top_rounded,
                                color: AppColors.terracottaDeep,
                                background: AppColors.warm,
                              ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Detail(
            icon: Icons.phone_outlined,
            text: account.phone ?? 'Sin teléfono',
            onTap: account.phone == null
                ? null
                : () => launchUrl(Uri.parse('tel:${account.phone}')),
          ),
          _Detail(
            icon: Icons.map_outlined,
            text: account.coverageZone ?? 'Sin zona de atención',
          ),
          _Detail(
            icon: Icons.event_outlined,
            text:
                'Registrada el ${formatDateTime(account.createdAt)} · ${account.reportsCount} reporte(s)',
          ),
          const SizedBox(height: 12),
          if (account.isVerified)
            PillButton(
              label: 'Retirar verificación',
              icon: Icons.remove_moderator_outlined,
              height: 46,
              foreground: AppColors.brick,
              background: AppColors.brickSoft,
              borderColor: AppColors.brickLine,
              onPressed: busy ? null : onRevoke,
            )
          else
            GradientButton(
              label: 'Verificar cuenta',
              icon: Icons.verified_user_rounded,
              height: 46,
              loading: busy,
              onPressed: onVerify,
            ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.forest),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.geist(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: onTap != null ? AppColors.leaf : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
    return onTap == null
        ? row
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: row,
          );
  }
}

class _EmptyAccounts extends StatelessWidget {
  const _EmptyAccounts();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 40,
            color: AppColors.forestMist,
          ),
          const SizedBox(height: 10),
          Text(
            'No hay cuentas en esta vista.',
            textAlign: TextAlign.center,
            style: GoogleFonts.geist(
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
