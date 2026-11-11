import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/models/scan_result.dart';
import '../../core/api/providers.dart';
import '../../core/api/scan_repository.dart';
import '../capture/capture_state.dart';

enum ScanStatus { idle, uploading, analysing, done, failed }

/// État de l'envoi : progression, résultat ou erreur.
class ScanState {
  final ScanStatus status;
  final double progress;
  final ScanResult? result;
  final ApiException? error;

  const ScanState({
    this.status = ScanStatus.idle,
    this.progress = 0,
    this.result,
    this.error,
  });
}

class ScanController extends Notifier<ScanState> {
  bool _running = false;

  @override
  ScanState build() => const ScanState();

  /// Envoie les 3 photos au dépôt (mock ou HTTP selon AppConfig).
  Future<void> send() async {
    if (_running) return;
    _running = true;

    final captured = ref.read(capturedPhotosProvider);
    final photos = <ScanPhoto>[
      for (final angle in CaptureAngle.values)
        if (captured[angle] != null)
          ScanPhoto(angle: angle.apiName, path: captured[angle]!),
    ];

    if (photos.length != CaptureAngle.values.length) {
      state = const ScanState(
        status: ScanStatus.failed,
        error: ApiException(
          'missing_photos',
          'Il manque des photos. Revenez en arrière pour les reprendre.',
        ),
      );
      _running = false;
      return;
    }

    state = const ScanState(status: ScanStatus.uploading);
    try {
      final result = await ref.read(scanRepositoryProvider).createScan(
        photos: photos,
        onProgress: (p) {
          state = ScanState(
            status: p >= 1 ? ScanStatus.analysing : ScanStatus.uploading,
            progress: p,
          );
        },
      );
      state = ScanState(
        status: ScanStatus.done,
        progress: 1,
        result: result,
      );
    } on ApiException catch (e) {
      state = ScanState(status: ScanStatus.failed, error: e);
    } catch (_) {
      state = const ScanState(
        status: ScanStatus.failed,
        error: ApiException('unknown', 'Une erreur est survenue. Réessayez.'),
      );
    } finally {
      _running = false;
    }
  }

  void reset() => state = const ScanState();
}

final scanControllerProvider =
    NotifierProvider<ScanController, ScanState>(ScanController.new);