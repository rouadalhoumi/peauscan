import 'dart:ui' show Rect;

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'
    show FaceDetector, FaceDetectorMode, FaceDetectorOptions, InputImage;

/// Détecte les visages d'une image (fichier) : rectangles en pixels de cette image.
typedef FaceFinder = Future<List<Rect>> Function(String imagePath);

/// Détection avec le modèle ML Kit, en mode précis (la photo est déjà prise).
Future<List<Rect>> mlKitFaceFinder(String imagePath) async {
  final detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.1,
    ),
  );
  try {
    final faces = await detector.processImage(InputImage.fromFilePath(imagePath));
    return [for (final f in faces) f.boundingBox];
  } finally {
    await detector.close();
  }
}