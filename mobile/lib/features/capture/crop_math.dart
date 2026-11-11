import 'dart:math' as math;
import 'dart:ui' show Rect, Size;

/// Marge autour de l'ovale : 8 % de sa largeur et de sa hauteur, de chaque côté.
const double kCropMargin = 0.08;

/// Convertit l'ovale (repère de l'écran) en rectangle de la photo (en pixels).
///
/// L'aperçu est affiché en « cover » : la photo est agrandie jusqu'à remplir
/// toute la vue, et ce qui dépasse est coupé de façon symétrique.
/// [mirror] : l'aperçu de la caméra frontale est un miroir de la photo, donc
/// l'axe horizontal est inversé. Le résultat est limité aux bords de la photo :
/// on ne crée jamais de bandes noires.
Rect computeCropRect({
  required Size view,
  required Size image,
  required Rect oval,
  required bool mirror,
  double margin = kCropMargin,
}) {
  final scale = math.max(view.width / image.width, view.height / image.height);
  final offsetX = (view.width - image.width * scale) / 2;
  final offsetY = (view.height - image.height * scale) / 2;

  final padded = Rect.fromLTRB(
    oval.left - oval.width * margin,
    oval.top - oval.height * margin,
    oval.right + oval.width * margin,
    oval.bottom + oval.height * margin,
  );

  var left = (padded.left - offsetX) / scale;
  var right = (padded.right - offsetX) / scale;
  final top = (padded.top - offsetY) / scale;
  final bottom = (padded.bottom - offsetY) / scale;

  if (mirror) {
    final mirroredLeft = image.width - right;
    final mirroredRight = image.width - left;
    left = mirroredLeft;
    right = mirroredRight;
  }

  return Rect.fromLTRB(left, top, right, bottom)
      .intersect(Rect.fromLTWH(0, 0, image.width, image.height));
}