import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huellas_uio/core/widgets/huellas_mascot.dart';

void main() {
  group('HuellasMascot', () {
    testWidgets('renderiza todos los estados sin errores', (tester) async {
      for (final mood in MascotMood.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: HuellasMascot(mood: mood, lookOffset: 0.5),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.byType(HuellasMascot), findsOneWidget);
      }
    });

    testWidgets('transiciona entre idle, coveringEyes, peeking y happy', (
      tester,
    ) async {
      var mood = MascotMood.idle;
      late StateSetter update;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return HuellasMascot(mood: mood, lookOffset: -0.4);
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      for (final next in [
        MascotMood.coveringEyes,
        MascotMood.peeking,
        MascotMood.happy,
      ]) {
        update(() => mood = next);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(HuellasMascot), findsOneWidget);
      }
    });

    testWidgets('respeta disableAnimations sin fallar', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: HuellasMascot(mood: MascotMood.onRoute, size: 80),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(HuellasMascot), findsOneWidget);
    });
  });
}
