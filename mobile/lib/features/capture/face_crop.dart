import 'dart:math' as math;
import 'dart:ui' show Rect, Size;

/// Marges ajoutées autour du visage détecté, en proportion de sa taille.
/// Le haut est plus grand pour inclure le front.
const double kFaceMarginSide = 0.30;
const double kFaceMarginTop = 0.40;
const double kFaceMarginBottom = 0.25;

/// Rectangle de recadrage autour d'un visage (en pixels de la photo).
Rect faceCropRect({
  required Rect face,
  required Size image,
  required double minSide,
}) {
  final padded = Rect.fromLTRB(
    face.left - face.width * kFaceMarginSide,
    face.top - face.height * kFaceMarginTop,
    face.right + face.width * kFaceMarginSide,
    face.bottom + face.height * kFaceMarginBottom,
  );
  return expandToMinSide(padded, image, minSide);
}

/// Agrandit [rect] autour de son centre pour que ses deux côtés fassent au
/// moins [minSide] (sans dépasser la photo), puis le décale pour qu'il reste
/// dans la photo : le rectangle n'est jamais réduit, donc jamais de bandes noires.
Rect expandToMinSide(Rect rect, Size bounds, double minSide) {
  final width = math.min(math.max(rect.width, minSide), bounds.width);
  final height = math.min(math.max(rect.height, minSide), bounds.height);
  final left = math.max(
    0.0,
    math.min(rect.center.dx - width / 2, bounds.width - width),
  );
  final top = math.max(
    0.0,
    math.min(rect.center.dy - height / 2, bounds.height - height),
  );
  return Rect.fromLTWH(left, top, width, height);
}