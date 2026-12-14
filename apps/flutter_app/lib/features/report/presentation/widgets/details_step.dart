import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/report_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../domain/entities/entities.dart';
import '../controllers/report_controller.dart';
import 'location_map_page.dart';

/// Paso 2: previsualización (RF02), ubicación (RF04), gravedad y condiciones (RF05).
class DetailsStep extends StatefulWidget {
  const DetailsStep({
    super.key,
    required this.controller,
    required this.onSubmit,
  });

  final ReportController controller;
  final VoidCallback onSubmit;

  @override
  State<DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends State<DetailsStep> {
  late final _description = TextEditingController(
    text: widget.controller.description,
  );

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final photo = c.photo!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Regresar',
              onPressed: c.changePhoto,
              style: IconButton.styleFrom(backgroundColor: AppColors.surface),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cuéntanos un poco más',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          offset: const Offset(0, 14),
          child: _PhotoPreview(
            photo: photo,
            continuedAnyway: c.continuedAnyway,
            onChange: c.changePhoto,
          ),
        ),
        const SizedBox(height: 18),
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          offset: const Offset(0, 14),
          child: _LocationCard(controller: c),
        ),
        const SizedBox(height: 24),
        SectionLabel('¿Cómo se ve?', required: true),
        const SizedBox(height: 10),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          offset: const Offset(0, 14),
          child: _SeveritySelector(
            value: c.severity,
            highlightMissing: c.severityMissing,
            onChanged: c.setSeverity,
          ),
        ),
        const SizedBox(height: 24),
        SectionLabel(
          '¿Qué le pasa?',
          trailing: Text(
            'Opcional, puedes elegir varias',
            style: GoogleFonts.atkinsonHyperlegibleNext(
              color: AppColors.muted,
              fontSize: 12.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final condition in AnimalCondition.values)
              _ConditionChip(
                condition: condition,
                selected: c.conditions.contains(condition),
                onTap: () => c.toggleCondition(condition),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Es solo lo que observas; no reemplaza un diagnóstico veterinario.',
          style: GoogleFonts.atkinsonHyperlegibleNext(
            color: AppColors.muted,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 24),
        const SectionLabel('Descripción o referencia'),
        const SizedBox(height: 10),
        TextField(
          controller: _description,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          onChanged: (v) => c.description = v,
          decoration: InputDecoration(
            hintText: 'Ej: Perrito café junto a la parada del parque, tiene collar rojo…',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              borderSide: const BorderSide(color: AppColors.leaf, width: 1.5),
            ),
          ),
        ),
        if (c.error != null) ...[
          const SizedBox(height: 8),
          NoticeBanner(message: c.error!, type: NoticeType.error),
        ],
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Enviar reporte',
          icon: Icons.send_rounded,
          loading: c.submitting,
          color: c.severity == Severity.urgente
              ? AppColors.brick
              : AppColors.anil,
          onPressed: widget.onSubmit,
        ),
      ],
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({
    required this.photo,
    required this.continuedAnyway,
    required this.onChange,
  });

  final PhotoAnalysis photo;
  final bool continuedAnyway;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.cardRadius),
            ),
            child: Container(
              color: AppColors.sand,
              constraints: BoxConstraints(maxHeight: isWide ? 300 : 210),
              width: double.infinity,
              child: Image.memory(
                photo.bytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: continuedAnyway
                        ? const StatusTag(
                            label: 'Se marcará «por verificar»',
                            icon: Icons.warning_amber_rounded,
                            color: AppColors.terracottaDeep,
                            background: AppColors.warm,
                          )
                        : const StatusTag(
                            label: 'Se ve un animal en la foto',
                            icon: Icons.verified_rounded,
                            color: AppColors.leaf,
                            background: AppColors.leafSoft,
                          ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onChange,
                  style: TextButton.styleFrom(foregroundColor: AppColors.anil),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    'Cambiar foto',
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// RF04: tarjeta de estado de ubicación con acciones rápidas.
class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.controller});

  final ReportController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final loc = c.location;
    final badge = switch (loc.source) {
      LocationSource.confirmada => const StatusTag(
        label: 'Ubicación confirmada en mapa',
        icon: Icons.check_circle_rounded,
        color: AppColors.forestDeep,
        background: AppColors.forestSoft,
      ),
      LocationSource.detectada => const StatusTag(
        label: 'Ubicación detectada',
        icon: Icons.near_me_rounded,
        color: AppColors.leaf,
        background: AppColors.forestTint,
      ),
      LocationSource.referencial => const StatusTag(
        label: 'Ubicación referencial (Quito)',
        icon: Icons.info_outline_rounded,
        color: AppColors.terracottaDeep,
        background: AppColors.warm,
      ),
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.forestTint,
                  borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
                ),
                child: const Icon(Icons.place_rounded, color: AppColors.forest),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dónde está el animal',
                      style: GoogleFonts.atkinsonHyperlegibleNext(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    badge,
                    const SizedBox(height: 8),
                    if (c.detectingLocation)
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Detectando ubicación actual…',
                              style: GoogleFonts.atkinsonHyperlegibleNext(
                                color: AppColors.muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        loc.sector,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    const SizedBox(height: 2),
                    Text(
                      formatCoords(loc.latitude, loc.longitude),
                      style: GoogleFonts.overpassMono(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (c.locationError != null) ...[
            const SizedBox(height: 12),
            NoticeBanner(message: c.locationError!, type: NoticeType.warning),
          ],
          const SizedBox(height: 14),
          // En tarjetas estrechas (teléfonos) los botones se apilan para que
          // sus textos se lean completos.
          LayoutBuilder(
            builder: (context, constraints) {
              final useMine = SecondaryButton(
                label: 'Usar mi ubicación',
                icon: Icons.my_location_rounded,
                height: 48,
                onPressed: c.detectingLocation ? null : c.detectLocation,
              );
              final adjust = PrimaryButton(
                label: 'Ajustar en el mapa',
                icon: Icons.map_rounded,
                height: 48,
                onPressed: () => _openMap(context),
              );
              if (constraints.maxWidth < 400) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [adjust, const SizedBox(height: 10), useMine],
                );
              }
              return Row(
                children: [
                  Expanded(child: useMine),
                  const SizedBox(width: 10),
                  Expanded(child: adjust),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openMap(BuildContext context) async {
    final c = controller;
    final loc = c.location;
    final selection = await showLocationMap(
      context,
      initial: LatLng(loc.latitude, loc.longitude),
      initialSector: loc.sector,
      resolveSector: c.resolveSector,
      locate: c.locateDevice,
    );
    if (selection != null) {
      c.confirmMapLocation(selection.point, selection.sector);
    }
  }
}

class _SeveritySelector extends StatelessWidget {
  const _SeveritySelector({
    required this.value,
    required this.highlightMissing,
    required this.onChanged,
  });

  final Severity? value;
  final bool highlightMissing;
  final ValueChanged<Severity> onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.all(highlightMissing ? 6 : 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: highlightMissing
            ? Border.all(color: AppColors.brick, width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          for (final severity in Severity.values) ...[
            Expanded(
              child: _SeverityTile(
                severity: severity,
                selected: value == severity,
                onTap: () => onChanged(severity),
              ),
            ),
            if (severity != Severity.values.last) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }
}

class _SeverityTile extends StatelessWidget {
  const _SeverityTile({
    required this.severity,
    required this.selected,
    required this.onTap,
  });

  final Severity severity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${severity.label}: ${severity.hint}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? severity.color : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: selected ? severity.color : AppColors.line),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: severity.color.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : AppColors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.18)
                          : severity.background,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      severity.icon,
                      color: selected ? Colors.white : severity.color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    severity.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.overpass(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: selected ? Colors.white : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    severity.hint,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontSize: 11.5,
                      color: selected
                          ? Colors.white.withValues(alpha: 0.88)
                          : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConditionChip extends StatelessWidget {
  const _ConditionChip({
    required this.condition,
    required this.selected,
    required this.onTap,
  });

  final AnimalCondition condition;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SelectableChip(
      label: condition.label,
      icon: condition.icon,
      selected: selected,
      onTap: onTap,
    );
  }
}
