import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/preferences.dart';

const _onboardingKey = 'onboarding_complete';

/// Retient si l'utilisateur a terminé l'onboarding (true) ou non (false).
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(_onboardingKey) ?? false;

  Future<void> complete() async {
    await ref.read(sharedPreferencesProvider).setBool(_onboardingKey, true);
    state = true;
  }

  /// Servira dans les Réglages (étape 8) pour revoir l'onboarding.
  Future<void> reset() async {
    await ref.read(sharedPreferencesProvider).setBool(_onboardingKey, false);
    state = false;
  }
}

final onboardingCompleteProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);