import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/report_ui.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/map_widgets.dart';
import '../../domain/entities/tracking_info.dart';
import '../../domain/usecases/get_case_status.dart';
import '../controllers/tracking_controller.dart';

/// RF08 (HU08): consulta pública del estado del reporte por código.
class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  late final _codeController = TextEditingController(
    text: widget.initialCode?.toUpperCase() ?? '',
  );
  late final TrackingController _controller = TrackingController(
    context.read<GetCaseStatus>(),
  )..addListener(_onChange);

  TrackingInfo? get _info => _controller.info;
  String? get _error => _controller.failure?.message;
  bool get _loading => _controller.loading;

  late final AppLifecycleListener _lifecycle;
  bool _appVisible = true;
  bool _tabVisible = true;

  void _onChange() {
    if (!mounted) return;
    final change = _controller.changeMessage;
    if (change != null) {
      _controller.clearChangeMessage();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(change),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    setState(() {});
  }

  /// RF08 (CA03): el refresco automático solo corre con la pantalla a la vista.
  void _syncAutoRefresh() {
    if (_appVisible && _tabVisible) {
      _controller.resumeAutoRefresh();
    } else {
      _controller.pauseAutoRefresh();
    }
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () {
        _appVisible = true;
        _syncAutoRefresh();
      },
      onHide: () {
        _appVisible = false;
        _syncAutoRefresh();
      },
    );
    if ((widget.initialCode ?? '').isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Las pestañas inactivas siguen montadas pero con TickerMode desactivado.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible != _tabVisible) {
      _tabVisible = visible;
      _syncAutoRefresh();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller
      ..removeListener(_onChange)
      ..dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _search({bool silent = false}) async {
    final code = GetCaseStatus.normalize(_codeController.text);
    final invalid = GetCaseStatus.validate(code);
    if (invalid != null) {
      _controller.showValidationError(invalid);
      return;
    }
    FocusScope.of(context).unfocus();
    // Un código nuevo se abre en su propia URL compartible; esa página hace la consulta.
    if (widget.initialCode == null ||
        GetCaseStatus.normalize(widget.initialCode!) != code) {
      context.go('/seguimiento/$code');
      return;
    }
    await _controller.load(code, silent: silent);
  }

  @override
  Widget build(BuildContext context) {
    return SoftBlobBackground(
      child: RefreshIndicator(
        color: AppColors.leaf,
        onRefresh: () => _info == null ? Future.value() : _search(silent: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 16, bottom: 40),
          child: ResponsiveCenter(
            maxWidth: 600,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BrandHeroBanner(
                  tagline: 'Sigue el avance de tu\nreporte sin crear cuenta.',
                  chipText: 'Consulta pública por código',
                  icon: Icons.track_changes_rounded,
                  compact: true,
                ),
                const SizedBox(height: 24),
                Text(
                  'Estado de mi reporte',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Ingresa el código que recibiste al enviar tu reporte.',
                  style: GoogleFonts.geist(
                    color: AppColors.muted,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 10,
                  style: AppTheme.mono(18, color: AppColors.ink),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                    TextInputFormatter.withFunction(
                      (_, value) =>
                          value.copyWith(text: value.text.toUpperCase()),
                    ),
                  ],
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    hintText: 'Ej. M38GBQV7W4',
                    counterText: '',
                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                GradientButton(
                  label: 'Consultar estado',
                  icon: Icons.search_rounded,
                  loading: _loading,
                  onPressed: _search,
                ),
                const SizedBox(height: 22),
                if (_error != null)
                  NoticeBanner(
                    type: NoticeType.error,
                    title: _controller.failure is NotFoundFailure
                        ? 'Código no encontrado'
                        : null,
                    message: _error!,
                  ),
                if (_info != null)
                  _TrackingResult(
                    info: _info!,
                    onRefresh: () => _search(silent: true),
                    refreshStatus: _AutoRefreshStatus(controller: _controller),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackingResult extends StatelessWidget {
  const _TrackingResult({
    required this.info,
    required this.onRefresh,
    required this.refreshStatus,
  });

  final TrackingInfo info;
  final VoidCallback onRefresh;
  final Widget refreshStatus;

  @override
  Widget build(BuildContext context) {
    final severity = info.severity;
    final status = caseStatusStyle(info.status);
    final hasPoint = info.latitude != null && info.longitude != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (info.linkedToCase != null) ...[
          NoticeBanner(
            type: NoticeType.info,
            message:
                'Tu reporte se unió al caso ${info.linkedToCase}. Aquí ves el avance de ese caso.',
          ),
          const SizedBox(height: 14),
        ],
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                child: SizedBox(
                  height: 200,
                  child: ReportPhoto(path: info.photoUrl),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(info.trackingCode, style: AppTheme.mono(14)),
                        const Spacer(),
                        StatusPill(
                          label: status.label,
                          color: status.color,
                          background: status.background,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      info.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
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
                        StatusPill(
                          label: 'Reportado ${timeAgo(info.createdAt)}',
                          icon: Icons.schedule_rounded,
                          color: AppColors.muted,
                          background: AppColors.sandDeep,
                        ),
                        for (final c in info.conditions)
                          StatusPill(
                            label: c.label,
                            icon: c.icon,
                            color: AppColors.forestDeep,
                            background: AppColors.forestTint,
                          ),
                      ],
                    ),
                    if (info.linkedReportsCount > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        '${info.linkedReportsCount + 1} personas reportaron este animal.',
                        style: GoogleFonts.geist(
                          color: AppColors.leaf,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(
                'Avance del rescate',
                trailing: TextButton.icon(
                  onPressed: onRefresh,
                  style: TextButton.styleFrom(foregroundColor: AppColors.leaf),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Actualizar'),
                ),
              ),
              const SizedBox(height: 8),
              _StatusTimeline(entries: info.timeline),
              const SizedBox(height: 4),
              refreshStatus,
              if (info.status == 'DESCARTADO' ||
                  info.status == 'CANCELADO') ...[
                const SizedBox(height: 8),
                NoticeBanner(
                  type: NoticeType.warning,
                  message: info.status == 'DESCARTADO'
                      ? 'Un rescatista revisó el reporte y lo descartó${info.discardReason != null ? ': ${info.discardReason}' : ''}.'
                      : 'El caso fue cancelado.',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LastNoteCard(note: info.lastNote),
        if (hasPoint) ...[
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CaseMapPreview(point: LatLng(info.latitude!, info.longitude!)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.place_rounded,
                      color: AppColors.forest,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        info.sector ?? 'Quito',
                        style: GoogleFonts.geist(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          googleMapsUrl(info.latitude!, info.longitude!),
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.leaf,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Google Maps'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.entries});

  final List<TimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 40,
                  child: Column(
                    children: [
                      _Dot(entry: entries[i]),
                      if (i < entries.length - 1)
                        Expanded(
                          child: Container(
                            width: 3,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: entries[i + 1].reached
                                  ? AppColors.leaf
                                  : AppColors.line,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18, top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entries[i].step.label,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: entries[i].reached
                                ? AppColors.ink
                                : AppColors.muted.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entries[i].at != null
                              ? formatDateTime(entries[i].at!)
                              : entries[i].step.description,
                          style: GoogleFonts.geist(
                            fontSize: 13,
                            color: entries[i].reached
                                ? AppColors.muted
                                : AppColors.muted.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.entry});

  final TimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: entry.reached ? AppColors.heroGradient : null,
        color: entry.reached ? null : AppColors.sand,
        shape: BoxShape.circle,
        border: Border.all(
          color: entry.current ? AppColors.forestMist : Colors.transparent,
          width: 4,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: Icon(
        entry.step.icon,
        size: 18,
        color: entry.reached ? Colors.white : AppColors.forestMist,
      ),
    );
  }
}

class _LastNoteCard extends StatelessWidget {
  const _LastNoteCard({required this.note});

  final RescuerNote? note;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.warm,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.terracottaDeep,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Última nota del rescatista',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: AppColors.terracottaDeep,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note?.note ?? 'Aún no hay notas. Te mostraremos aquí las novedades del rescate.',
                  style: GoogleFonts.geist(
                    fontSize: 14.5,
                    height: 1.4,
                    color: AppColors.ink,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    timeAgo(note!.createdAt),
                    style: GoogleFonts.geist(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// RF08 (CA03): indica si la consulta se está actualizando sola.
class _AutoRefreshStatus extends StatelessWidget {
  const _AutoRefreshStatus({required this.controller});

  final TrackingController controller;

  @override
  Widget build(BuildContext context) {
    final info = controller.info;
    final updated = controller.lastUpdated;
    final time = updated == null ? '' : DateFormat.Hms('es').format(updated);
    final seconds = controller.refreshInterval.inSeconds;

    final (IconData icon, Color color, String text) = switch (info) {
      _ when controller.refreshFailure != null => (
        Icons.cloud_off_rounded,
        AppColors.terracottaDeep,
        'Sin conexión: mostramos lo último consultado ($time). Se reintentará.',
      ),
      final i? when i.isClosed => (
        Icons.lock_clock_rounded,
        AppColors.muted,
        'Caso finalizado: ya no se actualiza. Consultado a las $time.',
      ),
      _ when controller.autoRefreshActive => (
        Icons.sync_rounded,
        AppColors.leaf,
        'Se actualiza solo cada $seconds s · última consulta $time',
      ),
      _ => (
        Icons.pause_circle_outline_rounded,
        AppColors.muted,
        'Actualización automática en pausa · última consulta $time',
      ),
    };

    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.geist(fontSize: 12.5, color: color),
          ),
        ),
      ],
    );
  }
}
