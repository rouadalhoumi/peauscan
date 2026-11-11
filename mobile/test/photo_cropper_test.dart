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

  const view = Size(400, 800);
  const oval = Rect.fromLTWH(100, 200, 200, 300);

  test('ovale + 8 % de marge, agrandi à 720 px, visage vérifié par ML Kit',
      () async {
    final source = makeSource(dir);
    String? seenPath;
    var seenExisted = false;

    final info = await cropSelfie(
      sourcePath: source.path,
      angle: CaptureAngle.front,
      viewSize: view,
      oval: oval,
      mirror: false,
      // L'image de détection fait 720 x 1280 (photo réduite d'un facteur 1,5).
      findFaces: (path) async {
        seenPath = path;
        seenExisted = File(path).existsSync();
        return [const Rect.fromLTWH(240, 480, 240, 320)];
      },
    );

    expect(info.cropByFace, isFalse);
    expect(info.cropX, 262);
    expect(info.cropY, 422);
    expect(info.regionWidth, 556);
    expect(info.regionHeight, 836);
    expect(info.width, 720);
    expect(info.height, 1083);
    expect(info.upscaled, isTrue);
    expect(info.meetsMinSide, isTrue);

    expect(info.faceFound, isTrue);
    expect(info.faceInside, isTrue);
    expect(info.faceLeft!, closeTo(98 / 556, 1e-6));

    final out = img.decodeJpg(File(info.path).readAsBytesSync())!;
    expect(out.width, 720);
    expect(out.height, 1083);

    expect(seenExisted, isTrue);
    expect(File(seenPath!).existsSync(), isFalse);
    expect(source.existsSync(), isFalse);
  });

  test('aucun visage trouvé : le recadrage est le même', () async {
    final source = makeSource(dir);

    final info = await cropSelfie(
      sourcePath: source.path,
      angle: CaptureAngle.front,
      viewSize: view,
      oval: oval,
      mirror: false,
      findFaces: (path) async => <Rect>[],
    );

    expect(info.faceFound, isFalse);
    expect(info.cropByFace, isFalse);
    expect(info.regionWidth, 556);
    expect(info.regionHeight, 836);
  });

  test('cropByFace : recadrage autour du visage, sans agrandissement',
      () async {
    final source = makeSource(dir);

    final info = await cropSelfie(
      sourcePath: source.path,
      angle: CaptureAngle.front,
      viewSize: view,
      oval: oval,
      mirror: false,
      cropByFace: true,
      findFaces: (path) async => [const Rect.fromLTWH(240, 480, 240, 320)],
    );

    expect(info.cropByFace, isTrue);
    expect(info.cropX, 180);
    expect(info.cropY, 528);
    expect(info.width, 720);
    expect(info.height, 792);
    expect(info.upscaled, isFalse);
    expect(info.guideLeft, closeTo(0.25, 1e-6));
    expect(info.guideRight, closeTo(0.75, 1e-6));
  });
}