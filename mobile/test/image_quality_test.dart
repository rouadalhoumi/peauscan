import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/features/capture/image_quality.dart';

const _w = 64;
const _h = 64;

Uint8List _uniform(int value) =>
    Uint8List(_w * _h)..fillRange(0, _w * _h, value);

Uint8List _noise() {
  final rnd = Random(42);
  return Uint8List.fromList(List.generate(_w * _h, (_) => rnd.nextInt(256)));
}

QualityResult _assess(Uint8List data) =>
    assessQuality(luma: data, width: _w, height: _h, rowStride: _w);

void main() {
  test('image uniforme moyenne : bien éclairée mais floue', () {
    final r = _assess(_uniform(128));
    expect(r.brightness, closeTo(128, 0.01));
    expect(r.issues, [QualityIssue.blurry]);
  });

  test('image très sombre : trop sombre', () {
    final r = _assess(_uniform(20));
    expect(r.issues, contains(QualityIssue.tooDark));
  });

  test('image très claire : trop lumineuse', () {
    final r = _assess(_uniform(240));
    expect(r.issues, contains(QualityIssue.tooBright));
  });

  test('image détaillée et bien éclairée : conditions correctes', () {
    final r = _assess(_noise());
    expect(r.isOk, isTrue);
    expect(r.sharpness, greaterThan(kMinSharpness));
  });
}