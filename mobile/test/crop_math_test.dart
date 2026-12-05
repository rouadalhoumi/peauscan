import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/features/capture/crop_math.dart';

void expectRect(Rect actual, double l, double t, double r, double b) {
  expect(actual.left, closeTo(l, 1e-6));
  expect(actual.top, closeTo(t, 1e-6));
  expect(actual.right, closeTo(r, 1e-6));
  expect(actual.bottom, closeTo(b, 1e-6));
}

void main() {
  const view = Size(400, 800);

  test('même format que la vue : l\'ovale + 8 % de marge', () {
    final rect = computeCropRect(
      view: view,
      image: const Size(400, 800),
      oval: const Rect.fromLTWH(100, 200, 200, 300),
      mirror: false,
    );
    expectRect(rect, 84, 176, 316, 524);
  });

  test('photo plus large que la vue : recadrage « cover » centré', () {
    final rect = computeCropRect(
      view: view,
      image: const Size(1000, 1000),
      oval: const Rect.fromLTWH(100, 200, 200, 300),
      mirror: false,
    );
    expectRect(rect, 355, 220, 645, 655);
  });

  test('miroir : l\'axe horizontal est inversé', () {
    const oval = Rect.fromLTWH(20, 200, 200, 300);
    final normal = computeCropRect(
      view: view,
      image: const Size(1000, 1000),
      oval: oval,
      mirror: false,
    );
    final mirrored = computeCropRect(
      view: view,
      image: const Size(1000, 1000),
      oval: oval,
      mirror: true,
    );
    expectRect(normal, 255, 220, 545, 655);
    expectRect(mirrored, 455, 220, 745, 655);
  });

  test('le rectangle reste dans la photo (pas de bandes noires)', () {
    final rect = computeCropRect(
      view: view,
      image: const Size(400, 800),
      oval: const Rect.fromLTWH(0, 0, 400, 800),
      mirror: false,
    );
    expectRect(rect, 0, 0, 400, 800);
  });
}