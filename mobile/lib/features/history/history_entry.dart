import '../../core/api/models/scan_result.dart';

/// Les trois problèmes suivis, dans l'ordre d'affichage.
const kProblems = ['acne', 'wrinkles', 'spots'];

/// Une analyse enregistrée sur le téléphone. On ne garde que les résultats
/// (scores, niveaux, conseils), jamais les photos du visage.
class HistoryEntry {
  final String id;
  final DateTime savedAt;
  final ProblemSummary acne;
  final ProblemSummary wrinkles;
  final ProblemSummary spots;
  final List<Recommendation> recommendations;
  final List<String> safetyNotes;

  const HistoryEntry({
    required this.id,
    required this.savedAt,
    required this.acne,
    required this.wrinkles,
    required this.spots,
    required this.recommendations,
    this.safetyNotes = const [],
  });

  /// Crée une entrée à partir d'un résultat, ou null si l'analyse n'a pas de
  /// scores (status normal ou incertain) : il n'y a rien à suivre dans ce cas.
  static HistoryEntry? tryFromResult(ScanResult result, {DateTime? now}) {
    if (!result.hasScores) return null;
    final date = now ?? DateTime.now();
    return HistoryEntry(
      id: date.microsecondsSinceEpoch.toString(),
      savedAt: date,
      acne: result.acne!,
      wrinkles: result.wrinkles!,
      spots: result.spots!,
      recommendations: result.recommendations,
      safetyNotes: result.safetyNotes,
    );
  }

  /// Résumé d'un problème : "acne", "wrinkles" ou "spots".
  ProblemSummary summaryOf(String problem) {
    switch (problem) {
      case 'acne':
        return acne;
      case 'wrinkles':
        return wrinkles;
      default:
        return spots;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'saved_at': savedAt.toIso8601String(),
        'acne': _summaryToJson(acne),
        'wrinkles': _summaryToJson(wrinkles),
        'spots': _summaryToJson(spots),
        'safety_notes': safetyNotes,
        'recommendations': [
          for (final r in recommendations) _recommendationToJson(r),
        ],
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: json['id'] as String,
      savedAt: DateTime.parse(json['saved_at'] as String),
      acne: ProblemSummary.fromJson(json['acne'] as Map<String, dynamic>),
      wrinkles:
          ProblemSummary.fromJson(json['wrinkles'] as Map<String, dynamic>),
      spots: ProblemSummary.fromJson(json['spots'] as Map<String, dynamic>),
      safetyNotes: (json['safety_notes'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>? ?? [])
          .map((r) => Recommendation.fromJson(r as Map<String, dynamic>))
          .toList(),
    );
  }
}

Map<String, dynamic> _summaryToJson(ProblemSummary s) => {
      'level': s.level.name,
      'score': s.score,
      'count': s.count,
      'area_pct': s.areaPct,
    };

Map<String, dynamic> _recommendationToJson(Recommendation r) => {
      'problem': r.problem,
      'level': r.level?.name,
      'ingredients': r.ingredients,
      'routine': {'morning': r.morning, 'evening': r.evening},
      'advice': r.advice,
      'see_professional': r.seeProfessional,
    };

/// Variation du score entre la dernière analyse et la précédente.
/// [newestFirst] est triée de la plus récente à la plus ancienne.
/// Renvoie null s'il y a moins de deux analyses.
int? scoreChange(List<HistoryEntry> newestFirst, String problem) {
  if (newestFirst.length < 2) return null;
  return newestFirst[0].summaryOf(problem).score -
      newestFirst[1].summaryOf(problem).score;
}