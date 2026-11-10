import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/features/capture/capture_state.dart';

void main() {
  test('setPhoto enregistre un chemin par angle, clear les efface', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(capturedPhotosProvider.notifier);
    notifier.setPhoto(CaptureAngle.front, 'face.jpg');
    notifier.setPhoto(CaptureAngle.left, 'gauche.jpg');

    final photos = container.read(capturedPhotosProvider);
    expect(photos[CaptureAngle.front], 'face.jpg');
    expect(photos.length, 2);

    notifier.clear();
    expect(container.read(capturedPhotosProvider), isEmpty);
  });

  test("les noms d'angle correspondent au contrat de l'API", () {
    expect(
      CaptureAngle.values.map((a) => a.apiName).toList(),
      ['front', 'left', 'right'],
    );
  });
}