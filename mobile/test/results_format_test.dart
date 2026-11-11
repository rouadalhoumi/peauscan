import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/models/scan_result.dart';
import 'package:peauscan/features/results/results_format.dart';

void main() {
  test('libellés des niveaux et des problèmes', () {
    expect(levelLabel(Level.low), 'Faible');
    expect(levelLabel(Level.moderate), 'Modéré');
    expect(levelLabel(Level.high), 'Élevé');
    expect(problemLabel('acne'), 'Acné');
    expect(problemLabel('wrinkles'), 'Rides');
    expect(problemLabel('spots'), 'Taches');
  });

  test('détail de l\'acné : nombre de boutons, singulier et pluriel', () {
    expect(
      problemDetail(const ProblemSummary(level: Level.low, score: 1, count: 9)),
      '9 boutons détectés',
    );
    expect(
      problemDetail(const ProblemSummary(level: Level.low, score: 1, count: 1)),
      '1 bouton détecté',
    );
  });

  test('détail des rides et taches : surface avec virgule', () {
    expect(
      problemDetail(
        const ProblemSummary(level: Level.low, score: 1, areaPct: 3.4),
      ),
      'Surface concernée : 3,4 %',
    );
  });

  test('date au format jj/mm/aaaa', () {
    expect(formatDate(DateTime(2026, 10, 8)), '08/10/2026');
  });
}