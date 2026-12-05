import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/models/scan_result.dart';
import 'package:peauscan/features/results/results_screen.dart';
import 'package:peauscan/features/results/scan_controller.dart';

final _result = ScanResult(
  scanId: 's1',
  createdAt: DateTime(2026, 10, 8),
  acne: const ProblemSummary(level: Level.moderate, score: 48, count: 9),
  wrinkles: const ProblemSummary(level: Level.low, score: 22, areaPct: 3.4),
  spots: const ProblemSummary(level: Level.high, score: 71, areaPct: 6.8),
  images: const [
    ScanImage(
      angle: 'front',
      overlayUrl: null,
      acneBoxes: [AcneBox(x: 0.4, y: 0.3, w: 0.04, h: 0.04, confidence: 0.9)],
    ),
  ],
  recommendations: const [
    Recommendation(
      problem: 'acne',
      level: Level.moderate,
      ingredients: ['niacinamide'],
      morning: ['Nettoyant doux'],
      evening: ['Acide salicylique'],
      advice: ['Produits non comédogènes'],
    ),
  ],
  disclaimer: "PeauScan n'est pas un dispositif médical.",
);

class _FakeScanController extends ScanController {
  @override
  ScanState build() =>
      ScanState(status: ScanStatus.done, progress: 1, result: _result);
}

void main() {
  testWidgets('affiche les 3 problèmes, leurs détails et l\'avertissement',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scanControllerProvider.overrideWith(_FakeScanController.new),
        ],
        child: const MaterialApp(home: ResultsScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Rides'), findsWidgets);
    expect(find.text('Taches'), findsWidgets);
    expect(find.text('9 boutons détectés'), findsOneWidget);
    expect(find.text('Surface concernée : 3,4 %'), findsOneWidget);
    expect(find.text('1 zone repérée'), findsOneWidget);
    expect(find.textContaining('pas un dispositif médical'), findsOneWidget);
  });
}