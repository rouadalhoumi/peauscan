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

  /// Zone découpée dans la photo d'origine (pixels).
  final int cropX;
  final int cropY;
  final int regionWidth;
  final int regionHeight;

  /// Image envoyée : la zone, agrandie si son côté court était sous le minimum.
  final int width;
  final int height;
  final int bytes;

  /// true : recadrage autour du visage. false : ovale du guide + marge.
  final bool cropByFace;

  /// Recadrage par l'ovale : miroir pris en compte, écart de format aperçu / photo.
  final bool mirrored;
  final double? aspectGap;

  /// Ce qui a guidé le recadrage (ovale ou visage), dans l'image, entre 0 et 1.
  final double guideLeft;
  final double guideTop;
  final double guideRight;
  final double guideBottom;

  /// Visage trouvé par ML Kit, dans l'image (peut dépasser 0..1), ou null.
  final double? faceLeft;
  final double? faceTop;
  final double? faceRight;
  final double? faceBottom;

  const CropInfo({
    required this.path,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.cropX,
    required this.cropY,
    required this.regionWidth,
    required this.regionHeight,
    required this.width,
    required this.height,
    required this.bytes,
    required this.cropByFace,
    required this.mirrored,
    required this.guideLeft,
    required this.guideTop,
    required this.guideRight,
    required this.guideBottom,
    this.aspectGap,
    this.faceLeft,
    this.faceTop,
    this.faceRight,
    this.faceBottom,
  });

  int get shorterSide => width < height ? width : height;
  bool get meetsMinSide => shorterSide >= kMinCropSide;
  bool get upscaled => width != regionWidth || height != regionHeight;
  bool get aspectMismatch =>
      !cropByFace && aspectGap != null && aspectGap! > 0.02;
  bool get faceFound => faceLeft != null;
  bool get faceInside =>
      faceFound &&
      faceLeft! >= 0 &&
      faceTop! >= 0 &&
      faceRight! <= 1 &&
      faceBottom! <= 1;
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