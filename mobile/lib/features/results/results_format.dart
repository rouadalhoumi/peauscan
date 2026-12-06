import 'dart:ui' show Color;

import '../../core/api/models/scan_result.dart';

/// Libellé du niveau ; vide si le niveau est absent (routine d'entretien).
String levelLabel(Level? level) {
  if (level == null) return '';
  switch (level) {
    case Level.low:
      return 'Faible';
    case Level.moderate:
      return 'Modéré';
    case Level.high:
      return 'Élevé';
  }
}

/// Couleurs sombres (bon contraste sur fond clair). Le niveau est aussi
/// écrit en toutes lettres : la couleur ne porte jamais seule l'information.
Color levelColor(Level level) {
  switch (level) {
    case Level.low:
      return const Color(0xFF2E7D32);
    case Level.moderate:
      return const Color(0xFFB45309);
    case Level.high:
      return const Color(0xFFB91C1C);
  }
}

String problemLabel(String problem) {
  switch (problem) {
    case 'acne':
      return 'Acné';
    case 'wrinkles':
      return 'Rides';
    case 'spots':
      return 'Taches';
    case 'normal':
      return 'Entretien de la peau';
    default:
      return problem;
  }
}

String formatPercent(double value) =>
    '${value.toStringAsFixed(1).replaceAll('.', ',')} %';

/// Détail sous le score : nombre de boutons (acné) ou surface (rides, taches).
String problemDetail(ProblemSummary summary) {
  final count = summary.count;
  if (count != null) {
    return count <= 1 ? '$count bouton détecté' : '$count boutons détectés';
  }
  final area = summary.areaPct;
  if (area != null) {
    return 'Surface concernée : ${formatPercent(area)}';
  }
  return '';
}

String formatDate(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}