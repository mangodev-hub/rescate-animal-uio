import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/user_role_ui.dart';
import '../../domain/entities/managed_account.dart';
import '../../domain/entities/operational_metrics.dart';
import '../../domain/entities/system_config.dart';
import '../controllers/admin_controller.dart';

/// Crea el controlador del panel (inyectado desde el contenedor de dependencias).
typedef AdminControllerFactory = AdminController Function();

enum _AdminTab { indicadores, parametros, usuarios }

extension on AccountFilter {
  String get label => switch (this) {
    AccountFilter.pendientes => 'Pendientes',
    AccountFilter.verificadas => 'Verificadas',
    AccountFilter.todasRescate => 'Solo rescate',
    AccountFilter.todosUsuarios => 'Todos',
  };
}

/// RF01 / HU12 / HU13: panel privado del administrador (indicadores, umbrales
/// y gestión de cuentas/roles). Ruta `/admin`; protegida en backend con `requireAdmin`.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late final AdminController _controller =
      context.read<AdminControllerFactory>()()..addListener(_onChange);

  _AdminTab _tab = _AdminTab.indicadores;

  final _radiusCtrl = TextEditingController();
  final _windowCtrl = TextEditingController();
  final _similarityCtrl = TextEditingController();
  final _weightSevCtrl = TextEditingController();
  final _weightAgeCtrl = TextEditingController();
  final _weightDistCtrl = TextEditingController();
  bool _configSynced = false;

  void _onChange() {
    if (!mounted) return;
    final cfg = _controller.config;
    if (cfg != null && !_configSynced) {
      _syncControllers(cfg);
      _configSynced = true;
    }
    setState(() {});
  }

  void _syncControllers(SystemConfig cfg) {
    _radiusCtrl.text = cfg.duplicateRadiusMeters.toString();
    _windowCtrl.text = cfg.duplicateWindowMinutes.toString();
    _similarityCtrl.text = cfg.duplicateMinTextSimilarity.toStringAsFixed(2);
    _weightSevCtrl.text = cfg.weightSeverity.toStringAsFixed(2);
    _weightAgeCtrl.text = cfg.weightAge.toStringAsFixed(2);
    _weightDistCtrl.text = cfg.weightDistance.toStringAsFixed(2);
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
    for (final c in [
      _radiusCtrl,
      _windowCtrl,
      _similarityCtrl,
      _weightSevCtrl,
      _weightAgeCtrl,
      _weightDistCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmVerifyOrRevoke(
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

  Future<void> _editRole(ManagedAccount account) async {
    var selected = account.role;
    final nextRole = await showDialog<UserRole>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Editar rol de ${account.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final role in UserRole.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(role.label),
                  trailing: Icon(
                    selected == role
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected == role ? AppColors.leaf : AppColors.muted,
                  ),
                  onTap: () => setDialogState(() => selected = role),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Guardar rol'),
            ),
          ],
        ),
      ),
    );
    if (nextRole == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final result = await _controller.changeRole(account, nextRole);
    messenger.showSnackBar(
      SnackBar(content: Text(result.fold((f) => f.message, (m) => m))),
    );
  }

  Future<void> _saveParameters() async {
    final messenger = ScaffoldMessenger.of(context);
    final radius = int.tryParse(_radiusCtrl.text.trim());
    final window = int.tryParse(_windowCtrl.text.trim());
    final sim = double.tryParse(_similarityCtrl.text.trim());
    final wSev = double.tryParse(_weightSevCtrl.text.trim());
    final wAge = double.tryParse(_weightAgeCtrl.text.trim());
    final wDist = double.tryParse(_weightDistCtrl.text.trim());

    if ([radius, window, sim, wSev, wAge, wDist].contains(null)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Revisa que todos los parámetros tengan números válidos.',
          ),
        ),
      );
      return;
    }

    final result = await _controller.saveConfig(
      SystemConfig(
        duplicateRadiusMeters: radius!,
        duplicateWindowMinutes: window!,
        duplicateMinTextSimilarity: sim!,
        weightSeverity: wSev!,
        weightAge: wAge!,
        weightDistance: wDist!,
      ),
    );
    if (!mounted) return;
    result.fold(
      (f) => messenger.showSnackBar(SnackBar(content: Text(f.message))),
      (saved) {
        _syncControllers(saved);
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Parámetros guardados. Aplican de inmediato a nuevos reportes y prioridades.',
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;

    return Scaffold(
      body: PageBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.leaf,
            onRefresh: () async {
              _configSynced = false;
              await c.load();
            },
            child: ListView(
              padding: pageScrollPadding(context, top: 12),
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
                          const StatusTag(
                            label: 'Solo administrador',
                            icon: Icons.admin_panel_settings_rounded,
                            color: AppColors.terracottaDeep,
                            background: AppColors.warm,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Administración operativa',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Indicadores de desempeño, umbrales de algoritmos y gestión de cuentas.',
                        style: GoogleFonts.atkinsonHyperlegibleNext(
                          color: AppColors.muted,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            SelectableChip(
                              label: 'Indicadores',
                              icon: Icons.analytics_outlined,
                              selected: _tab == _AdminTab.indicadores,
                              onTap: () =>
                                  setState(() => _tab = _AdminTab.indicadores),
                            ),
                            const SizedBox(width: 8),
                            SelectableChip(
                              label: 'Parámetros',
                              icon: Icons.tune_rounded,
                              selected: _tab == _AdminTab.parametros,
                              onTap: () =>
                                  setState(() => _tab = _AdminTab.parametros),
                            ),
                            const SizedBox(width: 8),
                            SelectableChip(
                              label: 'Usuarios y roles',
                              icon: Icons.people_outline_rounded,
                              selected: _tab == _AdminTab.usuarios,
                              onTap: () =>
                                  setState(() => _tab = _AdminTab.usuarios),
                            ),
                          ],
                        ),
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
                      else
                        switch (_tab) {
                          _AdminTab.indicadores => _MetricsSection(
                            metrics: c.metrics,
                          ),
                          _AdminTab.parametros => _ConfigSection(
                            radiusCtrl: _radiusCtrl,
                            windowCtrl: _windowCtrl,
                            similarityCtrl: _similarityCtrl,
                            weightSevCtrl: _weightSevCtrl,
                            weightAgeCtrl: _weightAgeCtrl,
                            weightDistCtrl: _weightDistCtrl,
                            saving: c.savingConfig,
                            onSave: _saveParameters,
                          ),
                          _AdminTab.usuarios => _AccountsSection(
                            controller: c,
                            onVerifyOrRevoke: _confirmVerifyOrRevoke,
                            onEditRole: _editRole,
                          ),
                        },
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

class _MetricsSection extends StatelessWidget {
  const _MetricsSection({required this.metrics});

  final OperationalMetrics? metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    if (m == null) {
      return const NoticeBanner(
        type: NoticeType.info,
        message: 'Aún no hay métricas disponibles.',
      );
    }

    final avgText = m.avgResponseMinutes == null
        ? 'Sin datos'
        : m.avgResponseMinutes! < 60
        ? '${m.avgResponseMinutes} min'
        : '${(m.avgResponseMinutes! / 60).toStringAsFixed(1)} h';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 560;
            final cardWidth = twoColumns
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _KpiCard(
                  width: cardWidth,
                  icon: Icons.timer_outlined,
                  label: 'Tiempo medio de atención',
                  value: avgText,
                  color: AppColors.forestDeep,
                ),
                _KpiCard(
                  width: cardWidth,
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Casos resueltos',
                  value: '${m.resolvedCases} / ${m.totalCases}',
                  color: AppColors.leaf,
                ),
                _KpiCard(
                  width: cardWidth,
                  icon: Icons.merge_type_rounded,
                  label: 'Duplicados detectados',
                  value: '${m.detectedDuplicates}',
                  color: AppColors.terracottaDeep,
                ),
                _KpiCard(
                  width: cardWidth,
                  icon: Icons.warning_amber_rounded,
                  label: 'Alertas críticas abiertas',
                  value: '${m.openCriticalAlerts}',
                  color: AppColors.brick,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Zonas de mayor incidencia'),
              const SizedBox(height: 10),
              if (m.topZones.isEmpty)
                Text(
                  'Aún no hay reportes registrados.',
                  style: GoogleFonts.atkinsonHyperlegibleNext(
                    color: AppColors.muted,
                  ),
                )
              else
                for (final z in m.topZones)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.place_rounded,
                          size: 18,
                          color: AppColors.leaf,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            z.sector,
                            style: GoogleFonts.atkinsonHyperlegibleNext(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        StatusTag(
                          label: countLabel(z.count, 'caso', 'casos'),
                          color: AppColors.forestDeep,
                          background: AppColors.forestSoft,
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontSize: 12.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: GoogleFonts.overpass(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfigSection extends StatelessWidget {
  const _ConfigSection({
    required this.radiusCtrl,
    required this.windowCtrl,
    required this.similarityCtrl,
    required this.weightSevCtrl,
    required this.weightAgeCtrl,
    required this.weightDistCtrl,
    required this.saving,
    required this.onSave,
  });

  final TextEditingController radiusCtrl;
  final TextEditingController windowCtrl;
  final TextEditingController similarityCtrl;
  final TextEditingController weightSevCtrl;
  final TextEditingController weightAgeCtrl;
  final TextEditingController weightDistCtrl;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Detección de duplicados (Haversine + Coseno)'),
          const SizedBox(height: 10),
          TextField(
            controller: radiusCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Radio de distancia (metros)',
              hintText: 'Ej. 300',
              prefixIcon: Icon(Icons.radar_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: windowCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Ventana de tiempo (minutos)',
              hintText: 'Ej. 2880 (48 horas)',
              prefixIcon: Icon(Icons.timer_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: similarityCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Umbral mínimo de similitud de texto (0 a 1)',
              hintText: 'Ej. 0.10',
              prefixIcon: Icon(Icons.text_fields_rounded),
            ),
          ),
          const SizedBox(height: 18),
          const SectionLabel(
            'Pesos de priorización multicriterio (se normalizan a 1)',
          ),
          const SizedBox(height: 10),
          TextField(
            controller: weightSevCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Peso gravedad (w1)',
              hintText: 'Ej. 0.55',
              prefixIcon: Icon(Icons.priority_high_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: weightAgeCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Peso antigüedad (w2)',
              hintText: 'Ej. 0.25',
              prefixIcon: Icon(Icons.schedule_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: weightDistCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Peso distancia al rescatista (w3)',
              hintText: 'Ej. 0.20',
              prefixIcon: Icon(Icons.near_me_rounded),
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Guardar parámetros',
            icon: Icons.save_rounded,
            loading: saving,
            onPressed: saving ? null : onSave,
          ),
        ],
      ),
    );
  }
}

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({
    required this.controller,
    required this.onVerifyOrRevoke,
    required this.onEditRole,
  });

  final AdminController controller;
  final void Function(ManagedAccount, {required bool verify}) onVerifyOrRevoke;
  final void Function(ManagedAccount) onEditRole;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in AccountFilter.values)
              SelectableChip(
                label: f.label,
                selected: f == c.filter,
                onTap: () => c.changeFilter(f),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (c.accounts.isEmpty)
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
                        onVerify: () => onVerifyOrRevoke(account, verify: true),
                        onRevoke: () =>
                            onVerifyOrRevoke(account, verify: false),
                        onEditRole: () => onEditRole(account),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.busy,
    required this.onVerify,
    required this.onRevoke,
    required this.onEditRole,
  });

  final ManagedAccount account;
  final bool busy;
  final VoidCallback onVerify;
  final VoidCallback onRevoke;
  final VoidCallback onEditRole;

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
                  style: GoogleFonts.overpass(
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
                      account.name.isEmpty
                          ? 'Usuario sin nombre'
                          : account.name,
                      style: GoogleFonts.overpass(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.email,
                      style: GoogleFonts.atkinsonHyperlegibleNext(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusTag(
                          label: account.role.label,
                          icon: account.role == UserRole.fundacion
                              ? Icons.home_work_rounded
                              : Icons.health_and_safety_rounded,
                          color: AppColors.forestDeep,
                          background: AppColors.forestTint,
                        ),
                        account.isVerified
                            ? const StatusTag(
                                label: 'Activa',
                                icon: Icons.verified_rounded,
                                color: AppColors.forestDeep,
                                background: AppColors.forestSoft,
                              )
                            : const StatusTag(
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
                'Registrada el ${formatDateTime(account.createdAt)}. '
                '${account.reportsCount == 0 ? 'Sin reportes' : countLabel(account.reportsCount, 'reporte', 'reportes')}.',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (account.role.requiresVerification) ...[
                Expanded(
                  child: account.isVerified
                      ? SecondaryButton(
                          label: 'Retirar verificación',
                          icon: Icons.remove_moderator_outlined,
                          height: 44,
                          foreground: AppColors.brick,
                          background: AppColors.brickSoft,
                          borderColor: AppColors.brickLine,
                          onPressed: busy ? null : onRevoke,
                        )
                      : PrimaryButton(
                          label: 'Verificar cuenta',
                          icon: Icons.verified_user_rounded,
                          height: 44,
                          loading: busy,
                          onPressed: onVerify,
                        ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: SecondaryButton(
                  label: 'Editar rol',
                  icon: Icons.manage_accounts_rounded,
                  height: 44,
                  onPressed: busy ? null : onEditRole,
                ),
              ),
            ],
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
              style: GoogleFonts.atkinsonHyperlegibleNext(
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
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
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
            style: GoogleFonts.atkinsonHyperlegibleNext(
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
