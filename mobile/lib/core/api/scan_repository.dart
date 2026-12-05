import 'models/scan_result.dart';

/// Une photo à envoyer : l'angle ("front", "left", "right") et le chemin du fichier.
class ScanPhoto {
  final String angle;
  final String path;

  const ScanPhoto({required this.angle, required this.path});
}

/// Interface commune : l'écran ne sait pas si c'est le mock ou le vrai serveur.
abstract class ScanRepository {
  /// Envoie les photos et renvoie le résultat.
  /// [onProgress] reçoit une valeur entre 0.0 et 1.0 pendant l'envoi.
  Future<ScanResult> createScan({
    required List<ScanPhoto> photos,
    void Function(double progress)? onProgress,
  });

  /// GET /health : true si le serveur répond "ok".
  Future<bool> checkHealth();
}