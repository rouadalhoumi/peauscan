import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show Rect, Size;

import 'package:image/image.dart' as img;

import 'capture_state.dart';
import 'crop_info.dart';
import 'crop_math.dart';
import 'face_crop.dart';
import 'face_finder.dart';

/// Qualité JPEG de l'image envoyée.
const int kJpegQuality = 92;

/// Côté le plus long de l'image utilisée pour la détection du visage.
const int kDetectionMaxSide = 1280;

class _Prep {
  final int photoWidth;
  final int photoHeight;
  final int detWidth;
  final int detHeight;

  const _Prep(this.photoWidth, this.photoHeight, this.detWidth, this.detHeight);
}

class _CropJob {
  final String sourcePath;
  final String outputPath;
  final double viewWidth;
  final double viewHeight;
  final double ovalLeft;
  final double ovalTop;
  final double ovalRight;
  final double ovalBottom;
  final bool mirror;
  final double? previewAspect;

  /// Visage détecté (gauche, haut, droite, bas) en pixels de la photo, ou null.
  final List<double>? face;

  const _CropJob({
    required this.sourcePath,
    required this.outputPath,
    required this.viewWidth,
    required this.viewHeight,
    required this.ovalLeft,
    required this.ovalTop,
    required this.ovalRight,
    required this.ovalBottom,
    required this.mirror,
    required this.previewAspect,
    required this.face,
  });
}

/// Recadre la photo prise autour du visage détecté, en pleine résolution.
///
/// 1. La photo est redressée (EXIF) et réduite pour la détection.
/// 2. [findFaces] (ML Kit par défaut) trouve le visage ; s'il y en a plusieurs,
///    on garde le plus grand.
/// 3. On découpe la photo d'origine autour du visage, avec des marges, en
///    veillant à un côté court d'au moins 720 px. Aucun redimensionnement.
///
/// Si aucun visage n'est trouvé, on retombe sur le recadrage par l'ovale du
/// guide ([viewSize], [oval], [mirror], [previewAspect]). La photo d'origine
/// est supprimée une fois le recadrage écrit.
Future<CropInfo> cropSelfie({
  required String sourcePath,
  required CaptureAngle angle,
  required Size viewSize,
  required Rect oval,
  required bool mirror,
  double? previewAspect,
  FaceFinder? findFaces,
}) async {
  final dir = File(sourcePath).parent.path;
  final sep = Platform.pathSeparator;
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final detPath = '$dir${sep}scan_det_$stamp.jpg';
  final output = '$dir${sep}scan_${angle.apiName}_$stamp.jpg';

  // Décodage et encodage JPEG : hors du fil principal pour ne pas figer l'écran.
  final prep = await Isolate.run(() => _prepare(sourcePath, detPath));

  List<Rect> faces = const [];
  try {
    faces = await (findFaces ?? mlKitFaceFinder)(detPath);
  } catch (_) {
    faces = const []; // détection indisponible : repli sur l'ovale
  } finally {
    try {
      File(detPath).deleteSync();
    } catch (_) {}
  }

  List<double>? face;
  if (faces.isNotEmpty) {
    final biggest = faces.reduce(
      (a, b) => a.width * a.height >= b.width * b.height ? a : b,
    );
    final sx = prep.photoWidth / prep.detWidth;
    final sy = prep.photoHeight / prep.detHeight;
    face = [
      biggest.left * sx,
      biggest.top * sy,
      biggest.right * sx,
      biggest.bottom * sy,
    ];
  }

  final job = _CropJob(
    sourcePath: sourcePath,
    outputPath: output,
    viewWidth: viewSize.width,
    viewHeight: viewSize.height,
    ovalLeft: oval.left,
    ovalTop: oval.top,
    ovalRight: oval.right,
    ovalBottom: oval.bottom,
    mirror: mirror,
    previewAspect: previewAspect,
    face: face,
  );
  final info = await Isolate.run(() => _cropWork(job));

  try {
    await File(sourcePath).delete();
  } catch (_) {}
  return info;
}

/// Écrit une version redressée et réduite de la photo, pour la détection.
_Prep _prepare(String sourcePath, String detPath) {
  final decoded = img.decodeJpg(File(sourcePath).readAsBytesSync());
  if (decoded == null) {
    throw const FormatException('Photo illisible');
  }
  // Applique la rotation EXIF : la détection et le recadrage voient la même image.
  final photo = img.bakeOrientation(decoded);

  final longSide = math.max(photo.width, photo.height);
  final img.Image small;
  if (longSide > kDetectionMaxSide) {
    final k = kDetectionMaxSide / longSide;
    small = img.copyResize(
      photo,
      width: (photo.width * k).round(),
      height: (photo.height * k).round(),
      interpolation: img.Interpolation.linear,
    );
  } else {
    small = photo;
  }
  File(detPath).writeAsBytesSync(img.encodeJpg(small, quality: 90));
  return _Prep(photo.width, photo.height, small.width, small.height);
}

double _unit(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

CropInfo _cropWork(_CropJob job) {
  final decoded = img.decodeJpg(File(job.sourcePath).readAsBytesSync());
  if (decoded == null) {
    throw const FormatException('Photo illisible');
  }
  final photo = img.bakeOrientation(decoded);
  final imageSize = Size(photo.width.toDouble(), photo.height.toDouble());

  final faceValues = job.face;
  final Rect cropRect;
  final Rect guide; // visage (ou ovale), dans le repère de la photo
  if (faceValues != null) {
    guide = Rect.fromLTRB(
      faceValues[0],
      faceValues[1],
      faceValues[2],
      faceValues[3],
    );
    cropRect = faceCropRect(
      face: guide,
      image: imageSize,
      minSide: kMinCropSide.toDouble(),
    );
  } else {
    final view = Size(job.viewWidth, job.viewHeight);
    final oval = Rect.fromLTRB(
      job.ovalLeft,
      job.ovalTop,
      job.ovalRight,
      job.ovalBottom,
    );
    cropRect = computeCropRect(
      view: view,
      image: imageSize,
      oval: oval,
      mirror: job.mirror,
    );
    guide = computeCropRect(
      view: view,
      image: imageSize,
      oval: oval,
      mirror: job.mirror,
      margin: 0,
    );
  }

  final x = cropRect.left.round();
  final y = cropRect.top.round();
  final w = math.min(cropRect.right.round(), photo.width) - x;
  final h = math.min(cropRect.bottom.round(), photo.height) - y;
  if (w <= 0 || h <= 0) {
    throw const FormatException('Zone de recadrage vide');
  }

  final cropped = img.copyCrop(photo, x: x, y: y, width: w, height: h);
  final jpg = img.encodeJpg(cropped, quality: kJpegQuality);
  File(job.outputPath).writeAsBytesSync(jpg);

  final previewAspect = job.previewAspect;
  final aspectGap = previewAspect == null
      ? null
      : ((photo.width / photo.height) - previewAspect).abs() / previewAspect;

  return CropInfo(
    path: job.outputPath,
    sourceWidth: photo.width,
    sourceHeight: photo.height,
    cropX: x,
    cropY: y,
    width: w,
    height: h,
    bytes: jpg.length,
    faceDetected: faceValues != null,
    mirrored: job.mirror,
    guideLeft: _unit((guide.left - x) / w),
    guideTop: _unit((guide.top - y) / h),
    guideRight: _unit((guide.right - x) / w),
    guideBottom: _unit((guide.bottom - y) / h),
    aspectGap: aspectGap,
  );
}