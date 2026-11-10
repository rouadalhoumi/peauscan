import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Les 3 angles de prise de vue, avec le nom attendu par l'API (contrat).
enum CaptureAngle {
  front('front', 'Face', 'Regardez droit devant vous'),
  left('left', 'Profil gauche', 'Tournez légèrement à gauche'),
  right('right', 'Profil droit', 'Tournez légèrement à droite');

  const CaptureAngle(this.apiName, this.label, this.prompt);

  final String apiName; // "front" | "left" | "right"
  final String label; // affiché à l'écran de relecture
  final String prompt; // consigne affichée pendant la prise de vue
}

/// Chemins des photos prises (un par angle). L'envoi (étape 5) les lira ici.
class CapturedPhotosNotifier extends Notifier<Map<CaptureAngle, String>> {
  @override
  Map<CaptureAngle, String> build() => {};

  void setPhoto(CaptureAngle angle, String path) {
    state = {...state, angle: path};
  }

  void clear() => state = {};

}

final capturedPhotosProvider =
    NotifierProvider<CapturedPhotosNotifier, Map<CaptureAngle, String>>(
  CapturedPhotosNotifier.new,
);