import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/config/app_config.dart';

/// Écran d'accueil temporaire. L'onboarding et la capture viendront plus tard.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  // TEMPORAIRE : teste le repository et affiche un résumé. À supprimer à l'étape 3.
  Future<void> _testApi(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repo = ref.read(scanRepositoryProvider);
      final result = await repo.createScan(photos: const []);
      messenger.showSnackBar(SnackBar(
        content: Text(
          'OK : acné ${result.acne.score}, rides ${result.wrinkles.score}, '
          'taches ${result.spots.score}',
        ),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('PeauScan')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Analysez votre peau', style: textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(
                'Prenez 3 photos guidées de votre visage pour détecter '
                'l\'acné, les rides et les taches brunes.',
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'PeauScan n\'est pas un dispositif médical. '
                    'Les résultats ne remplacent pas l\'avis d\'un dermatologue.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                AppConfig.useMockApi
                    ? 'Mode : API simulée (mock)'
                    : 'Mode : serveur réel',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _testApi(context, ref),
                child: const Text('Tester l\'API (temporaire)'),
              ),
              const SizedBox(height: 12),
              const FilledButton(
                onPressed: null, // activé aux étapes 3 et 4
                child: Text('Commencer l\'analyse'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}