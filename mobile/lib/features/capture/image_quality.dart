import 'dart:typed_data';

/// Seuils de départ : à ajuster d'après les valeurs affichées sur le téléphone.
const double kMinBrightness = 60; // luminance moyenne (0 à 255)
const double kMaxBrightness = 200;
const double kMinSharpness = 15; // variance du laplacien

/// Affiche les valeurs mesurées sous le message (utile pour calibrer).
const bool kShowQualityDebug = true;

enum QualityIssue {
  tooDark('Trop sombre : placez-vous face à une source de lumière'),
  tooBright('Trop lumineux : évitez le contre-jour et le soleil direct'),
  blurry('Image floue : tenez le téléphone stable');

  const QualityIssue(this.message);

  final String message;
}

class QualityResult {
  final double brightness;
  final double sharpness;
  final List<QualityIssue> issues;

  const QualityResult({
    required this.brightness,
    required this.sharpness,
    required this.issues,
  });

  bool get isOk => issues.isEmpty;
}

/// Analyse la zone centrale (moitié de la largeur et de la hauteur) du plan
/// de luminance [luma] d'une image caméra.
QualityResult assessQuality({
  required Uint8List luma,
  required int width,
  required int height,
  required int rowStride,
}) {
  final x0 = width ~/ 4;
  final x1 = width * 3 ~/ 4;
  final y0 = height ~/ 4;
  final y1 = height * 3 ~/ 4;

  // Luminosité : moyenne de la luminance (1 pixel sur 4 dans chaque sens).
  double sum = 0;
  int count = 0;
  for (var y = y0; y < y1; y += 4) {
    final row = y * rowStride;
    for (var x = x0; x < x1; x += 4) {
      sum += luma[row + x];
      count++;
    }
  }
  final brightness = count == 0 ? 0.0 : sum / count;

  // Netteté : variance du laplacien (peu de contours = image floue).
  double lapSum = 0;
  double lapSquares = 0;
  int lapCount = 0;
  for (var y = y0 + 1; y < y1 - 1; y += 2) {
    final row = y * rowStride;
    for (var x = x0 + 1; x < x1 - 1; x += 2) {
      final i = row + x;
      final lap = 4 * luma[i] -
          luma[i - 1] -
          luma[i + 1] -
          luma[i - rowStride] -
          luma[i + rowStride];
      lapSum += lap;
      lapSquares += lap * lap;
      lapCount++;
    }
  }
  final mean = lapCount == 0 ? 0.0 : lapSum / lapCount;
  final sharpness = lapCount == 0 ? 0.0 : lapSquares / lapCount - mean * mean;

  final issues = <QualityIssue>[
    if (brightness < kMinBrightness) QualityIssue.tooDark,
    if (brightness > kMaxBrightness) QualityIssue.tooBright,
    if (sharpness < kMinSharpness) QualityIssue.blurry,
  ];

  return QualityResult(
    brightness: brightness,
    sharpness: sharpness,
    issues: issues,
  );
}