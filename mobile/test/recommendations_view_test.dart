import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/models/scan_result.dart';
import 'package:peauscan/features/results/recommendations_view.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

const _acneHigh = Recommendation(
  problem: 'acne',
  level: Level.high,
  ingredients: [],
  morning: [],
  evening: [],
  advice: [],
  seeProfessional: true,
);

const _care = Recommendation(
  problem: 'normal',
  level: null,
  ingredients: [],
  morning: [],
  evening: [],
  advice: [],
);

void main() {
  testWidgets('liste vide : rien n\'est affiché, même avec des notes',
      (tester) async {
    await tester.pumpWidget(_wrap(const RecommendationsSection(
      recommendations: [],
      safetyNotes: ['Note 1'],
    )));

    expect(find.text('Nos conseils'), findsNothing);
    expect(find.text('• Note 1'), findsNothing);
  });

  testWidgets('see_professional : bandeau dermatologue et notes de sécurité',
      (tester) async {
    await tester.pumpWidget(_wrap(const RecommendationsSection(
      recommendations: [_acneHigh],
      safetyNotes: ['Note 1'],
    )));

    expect(find.text('Consultez un dermatologue'), findsOneWidget);
    expect(find.text('Niveau : Élevé'), findsOneWidget);
    expect(find.text('• Note 1'), findsOneWidget);
  });

  testWidgets('routine d\'entretien : ni niveau ni bandeau', (tester) async {
    await tester.pumpWidget(_wrap(const RecommendationsSection(
      recommendations: [_care],
      safetyNotes: [],
    )));

    expect(find.text('Entretien de la peau'), findsOneWidget);
    expect(find.textContaining('Niveau'), findsNothing);
    expect(find.text('Consultez un dermatologue'), findsNothing);
  });
}