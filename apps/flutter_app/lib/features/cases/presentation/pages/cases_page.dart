import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/report_ui.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/controllers/session_controller.dart';
import '../../domain/entities/case_report.dart';
import '../controllers/cases_controller.dart';

/// Crea el controlador de una lista (inyectado desde el contenedor de dependencias).
typedef CasesControllerFactory = CasesController Function({
  required bool rescuerPanel,
});

extension on RescuerFilter {
  String get label => switch (this) {
    RescuerFilter.porVerificar => 'Por verificar',
    RescuerFilter.activos => 'Activos',
    RescuerFilter.todos => 'Todos',
  };
}

/// «Casos»: historial del usuario y panel del rescatista verificado.
class CasesPage extends StatefulWidget {
  const CasesPage({super.key});

  @override
  State<CasesPage> createState() => _CasesPageState();
}

class _CasesPageState extends State<CasesPage> {
  bool _showPanel = true;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.user;

    return SoftBlobBackground(
      child: user == null
          ? const _LoggedOutView()
          : Column(
              children: [
                if (user.role.canRescue)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: _Segmented(
                        left: 'Panel de rescate',
                        right: 'Mis reportes',
                        leftSelected: _showPanel,
                        onChanged: (left) => setState(() => _showPanel = left),
                      ),
                    ),
                  ),
                Expanded(
                  child: user.role.canRescue && _showPanel
                      ? _CaseList(
                          key: ValueKey('panel-${session.token}'),
                          user: user,
                          rescuerPanel: true,
                        )
                      : _CaseList(
                          key: ValueKey('mine-${session.token}'),
                          user: user,
                          rescuerPanel: false,
                        ),
                ),
              ],
            ),
    );
  }
}

class _LoggedOutView extends StatelessWidget {
  const _LoggedOutView();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 16, bottom: 40),
      child: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BrandHeroBanner(
              tagline: 'Tus casos y alertas,\nen un solo lugar.',
              chipText: 'Ciudadanos y rescatistas',
              icon: Icons.folder_shared_rounded,
              compact: true,
            ),
            const SizedBox(height: 26),
            Text(
              'Mis casos',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Inicia sesión para ver el historial de tus reportes o, si eres rescatista verificado, la bandeja de alertas.',
              style: GoogleFonts.geist(
                color: AppColors.muted,
                fontSize: 15,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Iniciar sesión',
              icon: Icons.login_rounded,
              onPressed: () => context.go('/cuenta'),
            ),
            const SizedBox(height: 12),
            PillButton(
              label: 'Tengo un código de seguimiento',
              icon: Icons.qr_code_2_rounded,
              onPressed: () => context.go('/seguimiento'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaseList extends StatefulWidget {
  const _CaseList({super.key, required this.user, required this.rescuerPanel});

  final AppUser user;
  final bool rescuerPanel;

  @override
  State<_CaseList> createState() => _CaseListState();
}

class _CaseListState extends State<_CaseList> {
  late final CasesController _controller =
      context.read<CasesControllerFactory>()(rescuerPanel: widget.rescuerPanel)
        ..addListener(_onChange);
  _MineFilter _mineFilter = _MineFilter.todos;

  List<CaseReport> get _reports => _controller.reports;
  bool get _loading => _controller.loading;
  Failure? get _error => _controller.failure;

  void _onChange() {
    // 401: el token venció; se cierra la sesión local.
    if (_controller.failure is UnauthorizedFailure) {
      context.read<SessionController>().logout();
      return;
    }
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

  Future<void> _load() => _controller.load();

  Future<void> _discard(CaseReport report) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Descartar reporte?'),
        content: const Text(
          'Se marcará como DESCARTADO con el motivo «no es un animal».',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.brick),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _runAction(_controller.discard(report.id));
  }

  Future<void> _updateStatus(CaseReport report) async {
    final result = await showModalBottomSheet<(CaseStep, String)>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _StatusSheet(options: nextCaseSteps(report.status)),
    );
    if (result == null) return;
    await _runAction(
      _controller.updateStatus(
        report.id,
        result.$1,
        result.$2,
        currentStatus: report.status,
      ),
    );
  }

  Future<void> _runAction(Future<Result<String>> action) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await action;
    final message = result.fold((failure) => failure.message, (value) => value);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  List<CaseReport> get _visible {
    if (widget.rescuerPanel) return _reports;
    return switch (_mineFilter) {
      _MineFilter.todos => _reports,
      _MineFilter.activos => _reports.where((r) => r.isActive).toList(),
      _MineFilter.cerrados => _reports.where((r) => !r.isActive).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.rescuerPanel ? 'Panel de rescate' : 'Mis casos';
    final subtitle = widget.rescuerPanel
        ? 'Alertas ordenadas por prioridad. Revisa las fotos por verificar y actualiza el avance.'
        : 'Reportes que enviaste con tu cuenta. Toca uno para ver su estado.';

    return RefreshIndicator(
      color: AppColors.leaf,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 18, bottom: 40),
        children: [
          ResponsiveCenter(
            maxWidth: 920,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.geist(
                    color: AppColors.muted,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: widget.rescuerPanel
                        ? [
                            for (final f in RescuerFilter.values)
                              _FilterPill(
                                label: f.label,
                                selected: f == _controller.filter,
                                onTap: () => _controller.changeFilter(f),
                              ),
                          ]
                        : [
                            for (final f in _MineFilter.values)
                              _FilterPill(
                                label: f.label,
                                selected: f == _mineFilter,
                                onTap: () => setState(() => _mineFilter = f),
                              ),
                          ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  NoticeBanner(
                    type: _error is ForbiddenFailure
                        ? NoticeType.warning
                        : NoticeType.error,
                    title: _error is ForbiddenFailure
                        ? 'Acceso restringido (403)'
                        : null,
                    message: _error!.message,
                  )
                else if (_visible.isEmpty)
                  _EmptyState(rescuer: widget.rescuerPanel)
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
                          for (final report in _visible)
                            SizedBox(
                              width: width,
                              child: _CaseCard(
                                report: report,
                                rescuerPanel: widget.rescuerPanel,
                                onDiscard: () => _discard(report),
                                onUpdateStatus: () => _updateStatus(report),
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
    );
  }
}

enum _MineFilter {
  todos('Todos'),
  activos('Activos'),
  cerrados('Cerrados');

  const _MineFilter(this.label);
  final String label;
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({
    required this.report,
    required this.rescuerPanel,
    required this.onDiscard,
    required this.onUpdateStatus,
  });

  final CaseReport report;
  final bool rescuerPanel;
  final VoidCallback onDiscard;
  final VoidCallback onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final status = caseStatusStyle(report.status);
    final verification = verificationStyle(report.verificationStatus);
    final severity = report.severity;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.go('/seguimiento/${report.trackingCode}'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: ReportPhoto(path: report.photoUrl, size: 96),
                    ),
                    if (severity == Severity.urgente)
                      Positioned(
                        left: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppColors.brick,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.priority_high_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(report.trackingCode, style: AppTheme.mono(12.5)),
                          const Spacer(),
                          StatusPill(
                            label: status.label,
                            color: status.color,
                            background: status.background,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        report.description ?? 'Reporte rápido',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (severity != null)
                            StatusPill(
                              label: severity.label,
                              icon: severity.icon,
                              color: severity.color,
                              background: severity.background,
                            ),
                          for (final c in report.conditions)
                            StatusPill(
                              label: c.label,
                              color: AppColors.forestDeep,
                              background: AppColors.forestTint,
                            ),
                          if (rescuerPanel ||
                              report.verificationStatus != 'VERIFICADO')
                            StatusPill(
                              label: verification.label,
                              color: verification.color,
                              background: verification.background,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.place_rounded,
                size: 18,
                color: AppColors.forest,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  report.sector ?? 'Sin ubicación',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.geist(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.forestDeep,
                  ),
                ),
              ),
              if (report.hasPoint)
                IconButton(
                  tooltip: 'Abrir en Google Maps',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => launchUrl(
                    Uri.parse(
                      googleMapsUrl(report.latitude!, report.longitude!),
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(
                    Icons.open_in_new_rounded,
                    size: 18,
                    color: AppColors.leaf,
                  ),
                ),
              Text(
                timeAgo(report.createdAt),
                style: GoogleFonts.geist(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          if (rescuerPanel) ...[
            Text(
              'IA: ${report.detectedLabel ?? '—'} · Confianza ${((report.confidenceScore ?? 0) * 100).round()}%'
              '${report.linkedReportsCount > 0 ? ' · +${report.linkedReportsCount} reporte(s) unidos' : ''}',
              style: GoogleFonts.geist(fontSize: 12, color: AppColors.muted),
            ),
            if (report.lastNote != null) ...[
              const SizedBox(height: 6),
              Text(
                'Nota: ${report.lastNote}',
                style: GoogleFonts.geist(
                  fontSize: 12.5,
                  color: AppColors.terracottaDeep,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (report.discardReason != null) ...[
              const SizedBox(height: 6),
              Text(
                'Motivo de descarte: ${report.discardReason}',
                style: GoogleFonts.geist(
                  fontSize: 12.5,
                  color: AppColors.brick,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (report.canAdvance || report.canBeDiscarded) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (report.canAdvance)
                    Expanded(
                      child: GradientButton(
                        label: 'Actualizar estado',
                        icon: Icons.update_rounded,
                        height: 46,
                        onPressed: onUpdateStatus,
                      ),
                    ),
                  if (report.canBeDiscarded) ...[
                    if (report.canAdvance) const SizedBox(width: 10),
                    Expanded(
                      child: PillButton(
                        label: 'No es un animal',
                        icon: Icons.delete_outline_rounded,
                        height: 46,
                        foreground: AppColors.brick,
                        background: AppColors.brickSoft,
                        borderColor: AppColors.brickLine,
                        onPressed: onDiscard,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// RF08: el rescatista elige el nuevo estado y deja una nota pública.
class _StatusSheet extends StatefulWidget {
  const _StatusSheet({required this.options});

  /// Solo los pasos posteriores al estado actual (RF08).
  final List<CaseStep> options;

  @override
  State<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends State<_StatusSheet> {
  late CaseStep _selected = widget.options.first;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Actualizar estado',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'El ciudadano verá el cambio y tu nota al consultar su código.',
            style: GoogleFonts.geist(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          for (final step in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => setState(() => _selected = step),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: _selected == step ? AppColors.leaf : AppColors.line,
                    width: 1.4,
                  ),
                ),
                tileColor: _selected == step
                    ? AppColors.forestTint
                    : AppColors.surface,
                leading: Icon(step.icon, color: AppColors.forestDeep),
                title: Text(
                  step.label,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(step.description),
                trailing: Icon(
                  _selected == step
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: _selected == step
                      ? AppColors.leaf
                      : AppColors.forestMist,
                ),
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(
              hintText: 'Nota pública (ej. «Voy en camino, llego en 15 min»)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: const BorderSide(color: AppColors.leaf, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GradientButton(
            label: 'Guardar cambio',
            icon: Icons.check_rounded,
            onPressed: () =>
                Navigator.of(context).pop((_selected, _note.text.trim())),
          ),
        ],
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.left,
    required this.right,
    required this.leftSelected,
    required this.onChanged,
  });

  final String left;
  final String right;
  final bool leftSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, bool selected, bool value) => Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? AppColors.brandGradient : null,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          item(left, leftSelected, true),
          item(right, !leftSelected, false),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SelectablePill(label: label, selected: selected, onTap: onTap),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.rescuer});

  final bool rescuer;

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
          const Icon(Icons.pets_rounded, size: 40, color: AppColors.forestMist),
          const SizedBox(height: 10),
          Text(
            rescuer
                ? 'No hay reportes en esta vista.'
                : 'Aún no has enviado reportes con tu cuenta.',
            textAlign: TextAlign.center,
            style: GoogleFonts.geist(
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (!rescuer) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: 220,
              child: GradientButton(
                label: 'Reportar ahora',
                icon: Icons.add_a_photo_rounded,
                height: 48,
                onPressed: () => context.go('/'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
