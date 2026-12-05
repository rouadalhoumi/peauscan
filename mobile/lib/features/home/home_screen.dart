import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';

/// Temporary home screen. Onboarding and capture will be plugged in later.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              // Shows which API mode is active (useful while developing).
              Text(
                AppConfig.useMockApi ? 'Mode : API simulée (mock)' : 'Mode : serveur réel',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: null, // disabled until Step 3/4
                child: const Text('Commencer l\'analyse'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}