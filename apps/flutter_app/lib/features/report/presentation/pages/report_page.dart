import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    // En móvil el Paso 1 ocupa toda la pantalla con el mapa vivo de fondo.
    if (controller.step == ReportStep.photo && !isWide) {
      return PhotoStep(
        key: const ValueKey('photo-mobile'),
        uploading: controller.uploading,
        error: controller.error,
        location: controller.location,
        detectingLocation: controller.detectingLocation,
        onDetectLocation: controller.detectLocation,
        onTrackCode: () => context.go('/seguimiento'),
        onPhoto: (bytes) => _onPhoto(context, controller, bytes),
      );
    }

    final maxWidth = controller.step == ReportStep.photo ? 1080.0 : 600.0;

    return SoftBlobBackground(
      child: SingleChildScrollView(
        key: ValueKey(controller.step),
        padding: pageScrollPadding(context),
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: switch (controller.step) {
              ReportStep.photo => PhotoStep(
                key: const ValueKey('photo-desktop'),
                uploading: controller.uploading,
                error: controller.error,
                location: controller.location,
                detectingLocation: controller.detectingLocation,
                onDetectLocation: controller.detectLocation,
                onTrackCode: () => context.go('/seguimiento'),
                onPhoto: (bytes) => _onPhoto(context, controller, bytes),
              ),
              ReportStep.details => Column(
                key: const ValueKey('details'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ReportStepIndicator(currentStep: 2),
                  const SizedBox(height: 18),
                  DetailsStep(
                    controller: controller,
                    onSubmit: () => _onSubmit(context, controller),
                  ),
                ],
              ),
              ReportStep.done => Column(
                key: const ValueKey('done'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ReportStepIndicator(currentStep: 3),
                  const SizedBox(height: 18),
                  DoneStep(
                    created: controller.created!,
                    location: controller.location,
                    onNewReport: controller.reset,
                  ),
                ],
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
