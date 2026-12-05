import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Les préférences locales (petites valeurs stockées sur le téléphone).
/// La vraie valeur est fournie dans main.dart ; les tests en fournissent une fausse.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider doit être surchargé.');
});