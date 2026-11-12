import '../../core/api/models/scan_result.dart';

/// Avertissement affiché si le serveur n'en envoie pas.
const kDisclaimerFallback =
    "PeauScan n'est pas un dispositif médical. Les résultats ne remplacent pas l'avis d'un dermatologue.";

const kNormalMessage =
    "Aucun signe marqué d'acné, de rides ou de taches n'a été repéré sur vos photos. Ce résultat est une estimation, pas un avis médical.";

const kUncertainMessage =
    "L'analyse n'a pas pu conclure avec assez de certitude. Reprenez des photos bien éclairées, de face et de profil, puis réessayez. En cas de doute, demandez l'avis d'un dermatologue.";

/// Message neutre à afficher à la place des scores, ou null si les scores
/// peuvent être affichés.
String? resultNotice(ScanResult result) {
  if (result.hasScores) return null;
  return result.status == ResultStatus.normal
      ? kNormalMessage
      : kUncertainMessage;
}