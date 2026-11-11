import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_state.dart';

/// Côté court minimal demandé pour l'image envoyée (en pixels).
const int kMinCropSide = 720;

/// Ce qui a été fait pour une photo : sert à l'écran de debug.
class CropInfo {
  /// Fichier envoyé au serveur (le recadrage).
  final String path;

  /// Taille de la photo d'origine, après rotation EXIF.
  final int sourceWidth;
  final int sourceHeight;

  /// Zone recadrée, en pixels de la photo d'origine.
  final int cropX;
  final int cropY;
  final int width;
  final int height;

  final int bytes;

  /// true : recadrage autour du visage détecté. false : repli sur l'ovale.
  final bool faceDetected;

  /// Repli sur l'ovale uniquement : miroir pris en compte.
  final bool mirrored;

  /// Visage détecté (ou ovale en repli) dans le recadrage, entre 0 et 1.
  final double guideLeft;
  final double guideTop;
  final double guideRight;
  final double guideBottom;

  /// Repli sur l'ovale uniquement : écart entre le format de l'aperçu et de la photo.
  final double? aspectGap;

  const CropInfo({
    required this.path,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.cropX,
    required this.cropY,
    required this.width,
    required this.height,
    required this.bytes,
    required this.faceDetected,
    required this.mirrored,
    required this.guideLeft,
    required this.guideTop,
    required this.guideRight,
    required this.guideBottom,
    this.aspectGap,
  });

  int get shorterSide => width < height ? width : height;
  bool get meetsMinSide => shorterSide >= kMinCropSide;
  bool get aspectMismatch =>
      !faceDetected && aspectGap != null && aspectGap! > 0.02;
}

class CropInfoNotifier extends Notifier<Map<CaptureAngle, CropInfo>> {
  @override
  Map<CaptureAngle, CropInfo> build() => {};

  void setInfo(CaptureAngle angle, CropInfo info) =>
      state = {...state, angle: info};

  void clear() => state = {};
}

final cropInfoProvider =
    NotifierProvider<CropInfoNotifier, Map<CaptureAngle, CropInfo>>(
  CropInfoNotifier.new,
);