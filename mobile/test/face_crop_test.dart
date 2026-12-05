import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/features/capture/face_crop.dart';

void expectRect(Rect actual, double l, double t, double r, double b) {
  expect(actual.left, closeTo(l, 1e-6));
  expect(actual.top, closeTo(t, 1e-6));
  expect(actual.right, closeTo(r, 1e-6));
  expect(actual.bottom, closeTo(b, 1e-6));
}

void main() {
  const image = Size(1080, 1920);

  test('visage : marges ajoutées, largeur portée à 720 px', () {
    final rect = faceCropRect(
      face: const Rect.fromLTWH(340, 700, 400, 500),
      image: image,
      minSide: 720,
    );
    expectRect(rect, 180, 500, 900, 1325);
  });

  test('visage près du bord : le rectangle est décalé, pas réduit', () {
    final rect = faceCropRect(
      face: const Rect.fromLTWH(20, 700, 400, 500),
      image: image,
      minSide: 720,
    );
    expectRect(rect, 0, 500, 720, 1325);
  });

  test('photo plus petite que le minimum : on prend toute la largeur', () {
    final rect = expandToMinSide(
      const Rect.fromLTRB(100, 100, 300, 300),
      const Size(600, 1000),
      720,
    );
    expectRect(rect, 0, 0, 600, 720);
  });

  test('rectangle déjà assez grand : inchangé', () {
    final rect = expandToMinSide(
      const Rect.fromLTRB(100, 100, 900, 1000),
      image,
      720,
    );
    expectRect(rect, 100, 100, 900, 1000);
  });
}