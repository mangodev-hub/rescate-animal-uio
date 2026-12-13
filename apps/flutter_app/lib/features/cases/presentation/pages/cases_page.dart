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
import '../../../../core/widgets/huellas_mascot.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/controllers/session_controller.dart';
import '../../domain/entities/case_report.dart';
import '../../domain/entities/duplicate_pair.dart';
import '../controllers/cases_controller.dart';

/// Crea el controlador de una lista (inyectado desde el contenedor de dependencias).
typedef CasesControllerFactory = CasesController Function({
  required bool rescuerPanel,
});

extension on RescuerFilter {
  String get label => switch (this) {
    RescuerFilter.porPrioridad => 'Por prioridad',
    RescuerFilter.asignados => 'Asignados',
    RescuerFilter.posiblesDuplicados => 'Posibles duplicados',
    RescuerFilter.porVerificar => 'Por verificar',
    RescuerFilter.todos => 'Todos',
  };
}

/// «Casos»: historial del usuario y panel operativo del rescatista (HU09–HU11).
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
      padding: pageScrollPadding(context),
      child: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              eyebrow: 'CIUDADANOS Y RESCATISTAS',
              title: 'Mis casos',
              subtitle:
                  'Inicia sesión para ver tus reportes o, si eres rescatista verificado, gestionar alertas.',
              trailing: const HuellasMascot(
                mood: MascotMood.curious,
                size: 56,
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
  List<DuplicatePair> get _pairs => _controller.duplicatePairs;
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

  Future<void> _assign(CaseReport report) async {
    await _runAction(_controller.assign(report.id));
  }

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

  Future<void> _openAttentionSheet(CaseReport report) async {
    final result = await showModalBottomSheet<_AttentionAction>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _AttentionSheet(
        currentStatus: report.status,
        options: nextCaseSteps(report.status),
      ),
    );
    if (result == null) return;
    if (result.nextStep == null) {
      await _runAction(_controller.addNote(report.id, result.note));
    } else {
      await _runAction(
        _controller.updateStatus(
          report.id,
          result.nextStep!,
          result.note,
          currentStatus: report.status,
        ),
      );
    }
  }

  Future<void> _mergePair(DuplicatePair pair) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Unir reportes en un solo caso?'),
        content: Text(
          'Se consolidará ${pair.reportB.trackingCode} dentro de ${pair.reportA.trackingCode}, heredando la gravedad más alta y sumando los reportes unidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unir reportes'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _runAction(
      _controller.mergePair(
        duplicateId: pair.reportB.id,
        targetId: pair.reportA.id,
      ),
    );
  }

  Future<void> _dismissPair(DuplicatePair pair) async {
    await _runAction(
      _controller.dismissPair(
        reportAId: pair.reportA.id,
        reportBId: pair.reportB.id,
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
    final showingDuplicates =
        widget.rescuerPanel &&
        _controller.filter == RescuerFilter.posiblesDuplicados;
    final title = widget.rescuerPanel ? 'Panel de rescate' : 'Mis casos';
    final subtitle = showingDuplicates
        ? 'Pares de reportes cercanos con descripción similar (Haversine + similitud del coseno).'
        : widget.rescuerPanel
        ? 'Alertas ordenadas por prioridad multicriterio (gravedad, antigüedad y distancia).'
        : 'Reportes que enviaste con tu cuenta. Toca uno para ver su estado.';

    return RefreshIndicator(
      color: AppColors.leaf,
      onRefresh: _load,
      child: ListView(
        padding: pageScrollPadding(context, top: 18),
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
                else if (showingDuplicates)
                  _pairs.isEmpty
                      ? const _EmptyState(rescuer: true, duplicates: true)
                      : Column(
                          children: [
                            for (var i = 0; i < _pairs.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: FadeSlideIn(
                                  key: ValueKey(
                                    '${_pairs[i].reportA.id}-${_pairs[i].reportB.id}',
                                  ),
                                  delay: Duration(
                                    milliseconds: (i * 45).clamp(0, 270),
                                  ),
                                  child: _DuplicatePairCard(
                                    pair: _pairs[i],
                                    onMerge: () => _mergePair(_pairs[i]),
                                    onDismiss: () => _dismissPair(_pairs[i]),
                                  ),
                                ),
                              ),
                          ],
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
                          for (var i = 0; i < _visible.length; i++)
                            SizedBox(
                              width: width,
                              child: FadeSlideIn(
                                key: ValueKey(_visible[i].id),
                                delay: Duration(
                                  milliseconds: (i * 45).clamp(0, 270),
                                ),
                                offset: const Offset(0, 14),
                                child: _CaseCard(
                                  rank: widget.rescuerPanel ? i + 1 : null,
                                  report: _visible[i],
                                  rescuerPanel: widget.rescuerPanel,
                                  onAssign: () => _assign(_visible[i]),
                                  onDiscard: () => _discard(_visible[i]),
                                  onUpdateStatus: () =>
                                      _openAttentionSheet(_visible[i]),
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

class _DuplicatePairCard extends StatelessWidget {
  const _DuplicatePairCard({
    required this.pair,
    required this.onMerge,
    required this.onDismiss,
  });

  final DuplicatePair pair;
  final VoidCallback onMerge;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final simPct = pair.textSimilarity == null
        ? 'Sin texto comparable'
        : 'Similitud ${(pair.textSimilarity! * 100).round()}%';
    final timeLabel = pair.timeDiffMinutes < 60
        ? 'Dif. ${pair.timeDiffMinutes} min'
        : 'Dif. ${(pair.timeDiffMinutes / 60).toStringAsFixed(1)} h';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusPill(
                label: 'A ${pair.distanceMeters} m',
                icon: Icons.near_me_rounded,
                color: AppColors.leaf,
                background: AppColors.leafSoft,
              ),
              StatusPill(
                label: timeLabel,
                icon: Icons.schedule_rounded,
                color: AppColors.terracottaDeep,
                background: AppColors.warm,
              ),
              StatusPill(
                label: simPct,
                icon: Icons.text_fields_rounded,
                color: AppColors.forestDeep,
                background: AppColors.forestSoft,
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 560;
              final first = _PairItem(title: 'Caso principal sugerido', item: pair.reportA);
              final second = _PairItem(title: 'Posible duplicado', item: pair.reportB);
              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: first),
                    const SizedBox(width: 12),
                    Expanded(child: second),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [first, const SizedBox(height: 10), second],
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GradientButton(
                  label: 'Unir reportes',
                  icon: Icons.merge_type_rounded,
                  height: 46,
                  onPressed: onMerge,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PillButton(
                  label: 'Son distintos',
                  icon: Icons.call_split_rounded,
                  height: 46,
                  onPressed: onDismiss,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PairItem extends StatelessWidget {
  const _PairItem({required this.title, required this.item});

  final String title;
  final DuplicatePairReport item;

  @override
  Widget build(BuildContext context) {
    final severity = item.severity;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => context.go('/seguimiento/${item.trackingCode}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.field,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ReportPhoto(path: item.photoUrl, size: 68),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$title · ${item.trackingCode}',
                    style: GoogleFonts.geist(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.description ?? 'Reporte rápido',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.sector ?? 'Quito'} · ${timeAgo(item.createdAt)}'
                    '${severity != null ? ' · ${severity.label}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.geist(
                      fontSize: 12,
                      color: AppColors.muted,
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

class _CaseCard extends StatelessWidget {
  const _CaseCard({
    required this.report,
    required this.rescuerPanel,
    required this.onAssign,
    required this.onDiscard,
    required this.onUpdateStatus,
    this.rank,
  });

  final int? rank;
  final CaseReport report;
  final bool rescuerPanel;
  final VoidCallback onAssign;
  final VoidCallback onDiscard;
  final VoidCallback onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final status = caseStatusStyle(report.status);
    final verification = verificationStyle(report.verificationStatus);
    final severity = report.severity;
    final distanceLabel = report.distanceMeters == null
        ? null
        : report.distanceMeters! < 1000
        ? '${report.distanceMeters} m'
        : '${(report.distanceMeters! / 1000).toStringAsFixed(1)} km';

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
                          if (rank != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.ink,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '#$rank',
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              report.trackingCode,
                              style: AppTheme.mono(12.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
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
                          if (rescuerPanel && report.priorityScore != null)
                            StatusPill(
                              label:
                                  'Prioridad ${report.priorityScore!.toStringAsFixed(0)} pts',
                              icon: Icons.bolt_rounded,
                              color: AppColors.ink,
                              background: AppColors.sand,
                            ),
                          if (distanceLabel != null)
                            StatusPill(
                              label: 'A $distanceLabel',
                              icon: Icons.near_me_rounded,
                              color: AppColors.leaf,
                              background: AppColors.leafSoft,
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
            if (report.assignedToName != null) ...[
              const SizedBox(height: 4),
              Text(
                'Asignado a: ${report.assignedToName}',
                style: GoogleFonts.geist(
                  fontSize: 12.5,
                  color: AppColors.leaf,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (report.lastNote != null) ...[
              const SizedBox(height: 4),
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
              const SizedBox(height: 4),
              Text(
                'Motivo de descarte: ${report.discardReason}',
                style: GoogleFonts.geist(
                  fontSize: 12.5,
                  color: AppColors.brick,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (report.canBeAssigned ||
                report.canAdvance ||
                report.canAddNote ||
                report.canBeDiscarded) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (report.canBeAssigned)
                    SizedBox(
                      width: 175,
                      child: PillButton(
                        label: 'Asignarme este caso',
                        icon: Icons.person_add_alt_1_rounded,
                        height: 44,
                        foreground: AppColors.leaf,
                        background: AppColors.leafSoft,
                        borderColor: AppColors.leafLine,
                        onPressed: onAssign,
                      ),
                    ),
                  if (report.canAdvance || report.canAddNote)
                    SizedBox(
                      width: 185,
                      child: GradientButton(
                        label: report.canAdvance
                            ? 'Atender / Nota'
                            : 'Guardar nota',
                        icon: Icons.edit_note_rounded,
                        height: 44,
                        onPressed: onUpdateStatus,
                      ),
                    ),
                  if (report.canBeDiscarded)
                    SizedBox(
                      width: 185,
                      child: PillButton(
                        label: 'Descartar: no es un animal',
                        icon: Icons.delete_outline_rounded,
                        height: 44,
                        foreground: AppColors.brick,
                        background: AppColors.brickSoft,
                        borderColor: AppColors.brickLine,
                        onPressed: onDiscard,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AttentionAction {
  const _AttentionAction({required this.note, this.nextStep});

  final CaseStep? nextStep;
  final String note;
}

/// HU11 / RF08: permite avanzar el estado o guardar una nota de bitácora sin cambiarlo.
class _AttentionSheet extends StatefulWidget {
  const _AttentionSheet({required this.currentStatus, required this.options});

  final String currentStatus;
  final List<CaseStep> options;

  @override
  State<_AttentionSheet> createState() => _AttentionSheetState();
}

class _AttentionSheetState extends State<_AttentionSheet> {
  CaseStep? _selected;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selected = widget.options.isNotEmpty ? widget.options.first : null;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _saveNoteOnly() {
    final text = _note.text.trim();
    if (text.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escribe una nota de al menos 3 caracteres.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(_AttentionAction(note: text));
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Atención y bitácora del caso',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'El ciudadano verá las actualizaciones al consultar su código.',
              style: GoogleFonts.geist(color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            for (final step in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: () => setState(() => _selected = step),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: _selected == step
                          ? AppColors.leaf
                          : AppColors.line,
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
                  borderSide: const BorderSide(
                    color: AppColors.leaf,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_selected != null) ...[
              GradientButton(
                label: 'Cambiar a «${_selected!.label}»',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.of(context).pop(
                  _AttentionAction(
                    nextStep: _selected,
                    note: _note.text.trim(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            PillButton(
              label: 'Guardar nota (mantener estado)',
              icon: Icons.note_add_outlined,
              onPressed: _saveNoteOnly,
            ),
          ],
        ),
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.muted,
                ),
              ),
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
  const _EmptyState({required this.rescuer, this.duplicates = false});

  final bool rescuer;
  final bool duplicates;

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
          const HuellasMascot(mood: MascotMood.idle, size: 96),
          const SizedBox(height: 12),
          Text(
            duplicates
                ? 'No hay posibles duplicados pendientes por revisar.'
                : rescuer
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
