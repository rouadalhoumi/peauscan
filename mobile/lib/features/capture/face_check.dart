import 'dart:math' as math;
import 'dart:ui';

/// Seuils de départ : à ajuster d'après les valeurs affichées sur le téléphone.
const double kMinFaceRatio = 0.6; // hauteur du visage / hauteur de l'ovale
const double kMaxFaceRatio = 1.1;
const double kMaxCenterOffset = 0.15; // décalage du centre / taille de l'ovale

enum FaceIssue {
  noFace("Aucun visage détecté : placez votre visage dans l'ovale"),
  multipleFaces("Un seul visage doit apparaître dans l'image"),
  tooFar('Rapprochez le téléphone de votre visage'),
  tooClose('Éloignez un peu le téléphone'),
  offRight('Déplacez votre visage vers la gauche'),
  offLeft('Déplacez votre visage vers la droite'),
  offDown('Déplacez votre visage vers le haut'),
  offUp('Déplacez votre visage vers le bas');

  const FaceIssue(this.message);

  final String message;
}

class FaceCheck {
  final FaceIssue? issue;

  /// Mesures (pour le débogage et la calibration), nulles s'il n'y a pas
  /// exactement un visage.
  final double? ratio;
  final double? dx;
  final double? dy;

  const FaceCheck({this.issue, this.ratio, this.dx, this.dy});

  bool get isOk => issue == null;
}

/// Compare les visages détectés (déjà exprimés dans le repère de l'écran)
/// avec l'ovale de guidage.
FaceCheck assessFace({required List<Rect> faces, required Rect oval}) {
  if (faces.isEmpty) return const FaceCheck(issue: FaceIssue.noFace);
  if (faces.length > 1) return const FaceCheck(issue: FaceIssue.multipleFaces);

  final face = faces.first;
  final ratio = face.height / oval.height;
  final dx = (face.center.dx - oval.center.dx) / oval.width;
  final dy = (face.center.dy - oval.center.dy) / oval.height;

  FaceCheck result(FaceIssue? issue) =>
      FaceCheck(issue: issue, ratio: ratio, dx: dx, dy: dy);

  if (ratio < kMinFaceRatio) return result(FaceIssue.tooFar);
  if (ratio > kMaxFaceRatio) return result(FaceIssue.tooClose);
  if (dx > kMaxCenterOffset) return result(FaceIssue.offRight);
  if (dx < -kMaxCenterOffset) return result(FaceIssue.offLeft);
  if (dy > kMaxCenterOffset) return result(FaceIssue.offDown);
  if (dy < -kMaxCenterOffset) return result(FaceIssue.offUp);
  return result(null);
}

/// Convertit un rectangle exprimé dans l'image droite (après rotation) en
/// rectangle de l'écran : l'aperçu est recadré en mode « cover », et miroir
/// pour la caméra frontale.
Rect mapFaceToScreen({
  required Rect box,
  required Size imageSize,
  required Size screen,
  required bool mirror,
}) {
  final scale = math.max(
    screen.width / imageSize.width,
    screen.height / imageSize.height,
  );
  final offsetX = (screen.width - imageSize.width * scale) / 2;
  final offsetY = (screen.height - imageSize.height * scale) / 2;

  var left = box.left * scale + offsetX;
  var right = box.right * scale + offsetX;
  if (mirror) {
    final mirroredLeft = screen.width - right;
    right = screen.width - left;
    left = mirroredLeft;
  }
  return Rect.fromLTRB(
    left,
    box.top * scale + offsetY,
    right,
    box.bottom * scale + offsetY,
  );
}