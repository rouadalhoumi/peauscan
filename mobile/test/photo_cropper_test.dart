import 'dart:io';
import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:peauscan/features/capture/capture_state.dart';
import 'package:peauscan/features/capture/photo_cropper.dart';

File makeSource(Directory dir) {
  final photo = img.Image(width: 1080, height: 1920);
  img.fill(photo, color: img.ColorRgb8(200, 100, 50));
  return File('${dir.path}${Platform.pathSeparator}source.jpg')
    ..writeAsBytesSync(img.encodeJpg(photo, quality: 90));
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('peauscan_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('visage détecté : recadrage autour du visage, sans redimensionner',
      () async {
    final source = makeSource(dir);
    String? seenPath;
    var seenExisted = false;

    final info = await cropSelfie(
      sourcePath: source.path,
      angle: CaptureAngle.front,
      viewSize: const Size(400, 800),
      oval: const Rect.fromLTWH(100, 200, 200, 300),
      mirror: false,
      // L'image de détection fait 720 x 1280 (photo réduite d'un facteur 1,5).
      findFaces: (path) async {
        seenPath = path;
        seenExisted = File(path).existsSync();
        return [const Rect.fromLTWH(240, 480, 240, 320)];
      },
    );

    expect(info.faceDetected, isTrue);
    expect(info.sourceWidth, 1080);
    expect(info.sourceHeight, 1920);
    expect(info.cropX, 180);
    expect(info.cropY, 528);
    expect(info.width, 720);
    expect(info.height, 792);
    expect(info.meetsMinSide, isTrue);
    expect(info.guideLeft, closeTo(0.25, 1e-6));
    expect(info.guideRight, closeTo(0.75, 1e-6));

    final out = img.decodeJpg(File(info.path).readAsBytesSync())!;
    expect(out.width, 720);
    expect(out.height, 792);

    expect(seenExisted, isTrue);
    expect(File(seenPath!).existsSync(), isFalse);
    expect(source.existsSync(), isFalse);
  });

  test('aucun visage : repli sur le recadrage par l\'ovale', () async {
    final source = makeSource(dir);

    final info = await cropSelfie(
      sourcePath: source.path,
      angle: CaptureAngle.front,
      viewSize: const Size(400, 800),
      oval: const Rect.fromLTWH(100, 200, 200, 300),
      mirror: false,
      findFaces: (path) async => <Rect>[],
    );

    expect(info.faceDetected, isFalse);
    expect(info.width, 556);
    expect(info.height, 836);
    expect(info.meetsMinSide, isFalse);
    expect(source.existsSync(), isFalse);
  });
}