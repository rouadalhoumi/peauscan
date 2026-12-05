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

/// false : recadrage sur l'ovale du guide + 8 % de marge (cadrage attendu par
///         le modèle du serveur).
/// true  : recadrage autour du visage détecté.
/// Dans les deux cas, ML Kit détecte le visage pour la vérification (debug).
const bool kCropByFace = false;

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
  final bool cropByFace;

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
    required this.cropByFace,
    required this.face,
  });
}

/// Recadre la photo prise, en pleine résolution.
///
/// - Par défaut : rectangle de l'ovale du guide + 8 % de marge, converti de
///   l'aperçu ([viewSize], [oval]) vers la photo ([mirror] pour la caméra
///   frontale, [previewAspect] pour repérer un format d'aperçu différent).
/// - Avec [cropByFace] : rectangle autour du visage détecté.
///
/// Dans les deux cas, [findFaces] (ML Kit par défaut) cherche le visage dans la
/// photo : il sert à la vérification affichée par l'écran de debug.
/// Si le côté court est sous 720 px, l'image est agrandie (le cadrage reste le
/// même). La photo d'origine est supprimée une fois le recadrage écrit.
Future<CropInfo> cropSelfie({
  required String sourcePath,
  required CaptureAngle angle,
  required Size viewSize,
  required Rect oval,
  required bool mirror,
  double? previewAspect,
  FaceFinder? findFaces,
  bool cropByFace = kCropByFace,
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
    faces = const []; // détection indisponible : pas de vérification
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
    cropByFace: cropByFace && face != null,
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
  final faceRect = faceValues == null
      ? null
      : Rect.fromLTRB(
          faceValues[0],
          faceValues[1],
          faceValues[2],
          faceValues[3],
        );

  final Rect cropRect;
  final Rect guide; // ce qui guide le recadrage, dans le repère de la photo
  if (job.cropByFace && faceRect != null) {
    guide = faceRect;
    cropRect = faceCropRect(
      face: faceRect,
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

  var out = img.copyCrop(photo, x: x, y: y, width: w, height: h);

  // Côté court sous le minimum : on agrandit, le cadrage reste le même.
  final shorter = math.min(w, h);
  if (shorter < kMinCropSide) {
    final k = kMinCropSide / shorter;
    out = img.copyResize(
      out,
      width: (w * k).round(),
      height: (h * k).round(),
      interpolation: img.Interpolation.cubic,
    );
  }

  final jpg = img.encodeJpg(out, quality: kJpegQuality);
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
    regionWidth: w,
    regionHeight: h,
    width: out.width,
    height: out.height,
    bytes: jpg.length,
    cropByFace: job.cropByFace && faceRect != null,
    mirrored: job.mirror,
    aspectGap: aspectGap,
    guideLeft: _unit((guide.left - x) / w),
    guideTop: _unit((guide.top - y) / h),
    guideRight: _unit((guide.right - x) / w),
    guideBottom: _unit((guide.bottom - y) / h),
    faceLeft: faceRect == null ? null : (faceRect.left - x) / w,
    faceTop: faceRect == null ? null : (faceRect.top - y) / h,
    faceRight: faceRect == null ? null : (faceRect.right - x) / w,
    faceBottom: faceRect == null ? null : (faceRect.bottom - y) / h,
  );
}