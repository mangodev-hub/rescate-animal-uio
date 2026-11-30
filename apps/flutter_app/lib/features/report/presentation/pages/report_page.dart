import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/brand_widgets.dart';
import '../controllers/report_controller.dart';
import '../widgets/details_step.dart';
import '../widgets/done_step.dart';
import '../widgets/photo_step.dart';
import '../widgets/report_dialogs.dart';

/// Flujo guiado de reporte público: foto → detalles → confirmación.
class ReportPage extends StatelessWidget {
  const ReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ReportController>();
    final maxWidth = controller.step == ReportStep.photo ? 1080.0 : 600.0;

    return SoftBlobBackground(
      child: SingleChildScrollView(
        key: ValueKey(controller.step),
        padding: const EdgeInsets.only(top: 16, bottom: 40),
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: switch (controller.step) {
              ReportStep.photo => PhotoStep(
                key: const ValueKey('photo'),
                uploading: controller.uploading,
                error: controller.error,
                onPhoto: (bytes) => _onPhoto(context, controller, bytes),
              ),
              ReportStep.details => DetailsStep(
                key: const ValueKey('details'),
                controller: controller,
                onSubmit: () => _onSubmit(context, controller),
              ),
              ReportStep.done => DoneStep(
                key: const ValueKey('done'),
                created: controller.created!,
                location: controller.location,
                onNewReport: controller.reset,
              ),
            },
          ),
        ),
      ),
    );
  }

  Future<void> _onPhoto(
    BuildContext context,
    ReportController controller,
    Uint8List bytes,
  ) async {
    final analysis = await controller.processPhoto(bytes);
    if (analysis == null || analysis.isAnimalDetected || !context.mounted) {
      return;
    }

    final choice = await showNoAnimalDialog(context, analysis);
    if (choice == NoAnimalChoice.continueAnyway) {
      controller.continueAnyway();
    } else {
      controller.changePhoto();
    }
  }

  Future<void> _onSubmit(
    BuildContext context,
    ReportController controller,
  ) async {
    if (controller.submitting || !controller.validateDetails()) return;

    final candidates = await controller.findDuplicates();
    String? parentId;
    if (candidates.isNotEmpty) {
      if (!context.mounted) return;
      final decision = await showDuplicateSheet(context, candidates);
      if (decision == null) return; // cerró el aviso sin decidir
      parentId = decision.isEmpty ? null : decision;
    }
    await controller.submit(parentReportId: parentId);
  }
}
