import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/report_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/huellas_mascot.dart';
import '../../domain/entities/entities.dart';

enum NoAnimalChoice { changePhoto, continueAnyway }

/// RF03 (HU03): advertencia cuando la IA no detecta un animal.
Future<NoAnimalChoice?> showNoAnimalDialog(
  BuildContext context,
  PhotoAnalysis photo,
) {
  return showDialog<NoAnimalChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const HuellasMascot(mood: MascotMood.curious, size: 58),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Foto no válida',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
                child: Container(
                  color: AppColors.sand,
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: Image.memory(photo.bytes, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                photo.warning ?? 'No detectamos un animal en la imagen. Puedes cambiar la foto por una más clara o continuar para que un rescatista la verifique.',
                style: GoogleFonts.atkinsonHyperlegibleNext(
                  color: AppColors.muted,
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Cambiar foto',
                icon: Icons.photo_camera_rounded,
                onPressed: () =>
                    Navigator.of(context).pop(NoAnimalChoice.changePhoto),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: 'Continuar de todos modos',
                onPressed: () =>
                    Navigator.of(context).pop(NoAnimalChoice.continueAnyway),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Resultado del aviso de duplicados: `null` = cancelar, `''` = «No, es otro», id = «Sí, es el mismo».
Future<String?> showDuplicateSheet(
  BuildContext context,
  List<DuplicateCandidate> candidates,
) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (context) => _DuplicateSheet(candidates: candidates),
  );
}

class _DuplicateSheet extends StatefulWidget {
  const _DuplicateSheet({required this.candidates});

  final List<DuplicateCandidate> candidates;

  @override
  State<_DuplicateSheet> createState() => _DuplicateSheetState();
}

class _DuplicateSheetState extends State<_DuplicateSheet> {
  late String _selectedId = widget.candidates.first.id;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '¿Es este animal?',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                widget.candidates.length == 1
                    ? 'Alguien reportó un caso muy cerca hace poco. Si es el mismo, sumaremos tu información al caso existente.'
                    : 'Encontramos casos parecidos muy cerca. Elige el que sea el mismo animal o crea uno nuevo.',
                style: GoogleFonts.atkinsonHyperlegibleNext(
                  color: AppColors.muted,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              for (final c in widget.candidates) ...[
                _CandidateCard(
                  candidate: c,
                  selected: c.id == _selectedId,
                  selectable: widget.candidates.length > 1,
                  onTap: () => setState(() => _selectedId = c.id),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'Sí, es el mismo',
                icon: Icons.link_rounded,
                onPressed: () => Navigator.of(context).pop(_selectedId),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: 'No, es otro animal',
                icon: Icons.add_circle_outline_rounded,
                onPressed: () => Navigator.of(context).pop(''),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({
    required this.candidate,
    required this.selected,
    required this.selectable,
    required this.onTap,
  });

  final DuplicateCandidate candidate;
  final bool selected;
  final bool selectable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final severity = Severity.fromApi(candidate.severity);
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      onTap: selectable ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.forestTint : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(
            color: selected ? AppColors.leaf : AppColors.line,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
              child: ReportPhoto(path: candidate.photoUrl, size: 92),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusTag(
                        label: formatDistance(candidate.distanceMeters),
                        icon: Icons.near_me_rounded,
                        color: AppColors.forestDeep,
                        background: AppColors.forestSoft,
                      ),
                      StatusTag(
                        label: timeAgo(candidate.createdAt),
                        icon: Icons.schedule_rounded,
                        color: AppColors.terracottaDeep,
                        background: AppColors.warm,
                      ),
                      if (severity != null)
                        StatusTag(
                          label: severity.label,
                          color: severity.color,
                          background: severity.background,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    candidate.description ?? 'Sin descripción',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  if (candidate.sector != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      candidate.sector!,
                      style: GoogleFonts.atkinsonHyperlegibleNext(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  if (candidate.linkedReportsCount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      candidate.linkedReportsCount == 1
                          ? 'Otra persona ya lo reportó'
                          : '${candidate.linkedReportsCount} personas más ya lo reportaron',
                      style: GoogleFonts.atkinsonHyperlegibleNext(
                        color: AppColors.leaf,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (selectable)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? AppColors.leaf : AppColors.forestMist,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
