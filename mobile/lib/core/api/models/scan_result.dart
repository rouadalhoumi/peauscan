/// Niveau d'un problème : exactement "low" | "moderate" | "high" dans le contrat.
enum Level { low, moderate, high }

Level levelFromString(String value) {
  switch (value) {
    case 'low':
      return Level.low;
    case 'moderate':
      return Level.moderate;
    case 'high':
      return Level.high;
    default:
      throw FormatException('Niveau inconnu : $value');
  }
}

/// Résumé d'un problème (acné, rides ou taches).
/// `count` n'existe que pour l'acné, `areaPct` que pour rides et taches.
class ProblemSummary {
  final Level level;
  final int score;
  final int? count;
  final double? areaPct;

  const ProblemSummary({
    required this.level,
    required this.score,
    this.count,
    this.areaPct,
  });

  factory ProblemSummary.fromJson(Map<String, dynamic> json) {
    return ProblemSummary(
      level: levelFromString(json['level'] as String),
      score: (json['score'] as num).toInt(),
      count: (json['count'] as num?)?.toInt(),
      areaPct: (json['area_pct'] as num?)?.toDouble(),
    );
  }
}

/// Boîte autour d'un bouton d'acné, coordonnées normalisées entre 0 et 1.
class AcneBox {
  final double x, y, w, h, confidence;

  const AcneBox({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.confidence,
  });

  factory AcneBox.fromJson(Map<String, dynamic> json) {
    return AcneBox(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      w: (json['w'] as num).toDouble(),
      h: (json['h'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
    );
  }
}

/// Résultat pour une photo (face, gauche ou droite).
class ScanImage {
  final String angle;
  final String? overlayUrl; // null dans le mock
  final List<AcneBox> acneBoxes;

  const ScanImage({
    required this.angle,
    required this.overlayUrl,
    required this.acneBoxes,
  });

  factory ScanImage.fromJson(Map<String, dynamic> json) {
    return ScanImage(
      angle: json['angle'] as String,
      overlayUrl: json['overlay_url'] as String?,
      acneBoxes: (json['acne_boxes'] as List<dynamic>? ?? [])
          .map((b) => AcneBox.fromJson(b as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Conseils personnalisés pour un problème.
class Recommendation {
  final String problem; // "acne" | "wrinkles" | "spots"
  final Level level;
  final List<String> ingredients;
  final List<String> morning;
  final List<String> evening;
  final List<String> advice;

  const Recommendation({
    required this.problem,
    required this.level,
    required this.ingredients,
    required this.morning,
    required this.evening,
    required this.advice,
  });

  factory Recommendation.fromJson(Map<String, dynamic> json) {
    List<String> strings(dynamic v) =>
        (v as List<dynamic>? ?? []).map((e) => e as String).toList();

    final routine = json['routine'] as Map<String, dynamic>? ?? {};
    return Recommendation(
      problem: json['problem'] as String,
      level: levelFromString(json['level'] as String),
      ingredients: strings(json['ingredients']),
      morning: strings(routine['morning']),
      evening: strings(routine['evening']),
      advice: strings(json['advice']),
    );
  }
}

/// Réponse complète de POST /v1/scans.
class ScanResult {
  final String scanId;
  final DateTime createdAt;
  final ProblemSummary acne;
  final ProblemSummary wrinkles;
  final ProblemSummary spots;
  final List<ScanImage> images;
  final List<Recommendation> recommendations;
  final String disclaimer;

  const ScanResult({
    required this.scanId,
    required this.createdAt,
    required this.acne,
    required this.wrinkles,
    required this.spots,
    required this.images,
    required this.recommendations,
    required this.disclaimer,
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    final overall = json['overall'] as Map<String, dynamic>;
    return ScanResult(
      scanId: json['scan_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      acne: ProblemSummary.fromJson(overall['acne'] as Map<String, dynamic>),
      wrinkles:
          ProblemSummary.fromJson(overall['wrinkles'] as Map<String, dynamic>),
      spots: ProblemSummary.fromJson(overall['spots'] as Map<String, dynamic>),
      images: (json['images'] as List<dynamic>)
          .map((i) => ScanImage.fromJson(i as Map<String, dynamic>))
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>)
          .map((r) => Recommendation.fromJson(r as Map<String, dynamic>))
          .toList(),
      disclaimer: json['disclaimer'] as String,
    );
  }
}