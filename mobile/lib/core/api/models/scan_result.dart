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

/// Statut global de l'analyse ("status" dans le contrat).
/// - ok : les scores sont disponibles ;
/// - normal : aucun des trois problèmes n'a été repéré ;
/// - uncertain : le modèle ne peut pas conclure.
/// Champ absent = ok (mock et anciens contrats). Valeur inconnue = uncertain.
enum ResultStatus { ok, normal, uncertain }

ResultStatus resultStatusFromString(String? value) {
  switch (value) {
    case null:
    case 'ok':
      return ResultStatus.ok;
    case 'normal':
      return ResultStatus.normal;
    default:
      return ResultStatus.uncertain;
  }
}

List<String> _strings(dynamic v) =>
    (v as List<dynamic>? ?? []).map((e) => e as String).toList();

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

/// Boîte autour d'un bouton d'acné : x et y = coin haut-gauche, w et h =
/// largeur et hauteur, tout normalisé entre 0 et 1 sur l'image envoyée.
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
  final String? overlayUrl; // null en v1 (le modèle ne produit pas de masque)
  final List<AcneBox> acneBoxes; // vide en v1 (classificateur)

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

/// Conseils pour un problème, ou routine d'entretien.
/// `problem` vaut "acne", "wrinkles", "spots" ou "normal" (entretien).
/// `level` est null pour "normal".
class Recommendation {
  final String problem;
  final Level? level;
  final List<String> ingredients;
  final List<String> morning;
  final List<String> evening;
  final List<String> advice;
  final bool seeProfessional;

  const Recommendation({
    required this.problem,
    required this.level,
    required this.ingredients,
    required this.morning,
    required this.evening,
    required this.advice,
    this.seeProfessional = false,
  });

  factory Recommendation.fromJson(Map<String, dynamic> json) {
    final routine = json['routine'] as Map<String, dynamic>? ?? {};
    final rawLevel = json['level'] as String?;
    return Recommendation(
      problem: json['problem'] as String,
      level: rawLevel == null ? null : levelFromString(rawLevel),
      ingredients: _strings(json['ingredients']),
      morning: _strings(routine['morning']),
      evening: _strings(routine['evening']),
      advice: _strings(json['advice']),
      seeProfessional: json['see_professional'] as bool? ?? false,
    );
  }
}

/// Réponse complète de POST /v1/scans.
class ScanResult {
  final String scanId;
  final DateTime createdAt;
  final ResultStatus status;
  final ProblemSummary? acne;
  final ProblemSummary? wrinkles;
  final ProblemSummary? spots;
  final List<ScanImage> images;
  final List<Recommendation> recommendations;
  final List<String> safetyNotes;
  final String disclaimer;

  const ScanResult({
    required this.scanId,
    required this.createdAt,
    this.status = ResultStatus.ok,
    this.acne,
    this.wrinkles,
    this.spots,
    required this.images,
    required this.recommendations,
    this.safetyNotes = const [],
    required this.disclaimer,
  });

  /// Les scores ne sont affichés que si l'analyse est conclusive et complète.
  bool get hasScores =>
      status == ResultStatus.ok &&
      acne != null &&
      wrinkles != null &&
      spots != null;

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    final overall = json['overall'] as Map<String, dynamic>? ?? {};

    ProblemSummary? summary(String key) {
      final raw = overall[key];
      return raw is Map<String, dynamic> ? ProblemSummary.fromJson(raw) : null;
    }

    return ScanResult(
      scanId: json['scan_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      status: resultStatusFromString(json['status'] as String?),
      acne: summary('acne'),
      wrinkles: summary('wrinkles'),
      spots: summary('spots'),
      images: (json['images'] as List<dynamic>? ?? [])
          .map((i) => ScanImage.fromJson(i as Map<String, dynamic>))
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>? ?? [])
          .map((r) => Recommendation.fromJson(r as Map<String, dynamic>))
          .toList(),
      safetyNotes: _strings(json['safety_notes']),
      disclaimer: json['disclaimer'] as String? ?? '',
    );
  }
}