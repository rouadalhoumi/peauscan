import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/api_exception.dart';
import 'package:peauscan/core/api/models/scan_result.dart';
import 'package:peauscan/core/api/providers.dart';
import 'package:peauscan/core/api/scan_repository.dart';
import 'package:peauscan/features/capture/capture_state.dart';
import 'package:peauscan/features/results/scan_controller.dart';

class FakeRepository implements ScanRepository {
  final ScanResult? result;
  final ApiException? error;
  List<ScanPhoto> received = [];

  FakeRepository({this.result, this.error});

  @override
  Future<ScanResult> createScan({
    required List<ScanPhoto> photos,
    void Function(double progress)? onProgress,
  }) async {
    received = photos;
    onProgress?.call(1.0);
    if (error != null) throw error!;
    return result!;
  }

  @override
  Future<bool> checkHealth() async => true;
}

final fakeResult = ScanResult(
  scanId: 's1',
  createdAt: DateTime(2026, 11, 11),
  acne: const ProblemSummary(level: Level.low, score: 10, count: 2),
  wrinkles:
      const ProblemSummary(level: Level.moderate, score: 40, areaPct: 3.5),
  spots: const ProblemSummary(level: Level.high, score: 70, areaPct: 8),
  images: const [],
  recommendations: const [],
  disclaimer: 'test',
);

ProviderContainer makeContainer(
  ScanRepository repo, {
  bool withPhotos = true,
}) {
  final container = ProviderContainer(
    overrides: [scanRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  if (withPhotos) {
    final photos = container.read(capturedPhotosProvider.notifier);
    for (final angle in CaptureAngle.values) {
      photos.setPhoto(angle, 'photo_${angle.apiName}.jpg');
    }
  }
  return container;
}

void main() {
  test('envoie les 3 photos dans l\'ordre et renvoie le résultat', () async {
    final repo = FakeRepository(result: fakeResult);
    final container = makeContainer(repo);

    await container.read(scanControllerProvider.notifier).send();

    final state = container.read(scanControllerProvider);
    expect(state.status, ScanStatus.done);
    expect(state.result?.scanId, 's1');
    expect(
      repo.received.map((p) => p.angle).toList(),
      CaptureAngle.values.map((a) => a.apiName).toList(),
    );
  });

  test('une erreur de l\'API est conservée avec son code', () async {
    final repo = FakeRepository(
      error: const ApiException('timeout', 'Trop long.'),
    );
    final container = makeContainer(repo);

    await container.read(scanControllerProvider.notifier).send();

    final state = container.read(scanControllerProvider);
    expect(state.status, ScanStatus.failed);
    expect(state.error?.code, 'timeout');
  });

  test('photos manquantes : échec sans appeler l\'API', () async {
    final repo = FakeRepository(result: fakeResult);
    final container = makeContainer(repo, withPhotos: false);

    await container.read(scanControllerProvider.notifier).send();

    final state = container.read(scanControllerProvider);
    expect(state.status, ScanStatus.failed);
    expect(state.error?.code, 'missing_photos');
    expect(repo.received, isEmpty);
  });
}