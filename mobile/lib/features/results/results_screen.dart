import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models/scan_result.dart';
import '../capture/capture_state.dart';
import 'scan_controller.dart';

String _levelLabel(Level level) {
  switch (level) {
    case Level.low:
      return 'Faible';
    case Level.moderate:
      return 'Modéré';
    case Level.high:
      return 'Élevé';
  }
}

/// Écran provisoire : l'étape 6 le remplacera par le vrai écran de résultats.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(scanControllerProvider).result;

    if (result == null) {
      return const Scaffold(body: Center(child: Text('Aucun résultat.')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Résultats'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _ProblemTile(title: 'Acné', summary: result.acne),
                  _ProblemTile(title: 'Rides', summary: result.wrinkles),
                  _ProblemTile(title: 'Taches', summary: result.spots),
                  const SizedBox(height: 16),
                  Text(
                    result.disclaimer,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final controller =
                        ref.read(scanControllerProvider.notifier);
                    final photos = ref.read(capturedPhotosProvider.notifier);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    controller.reset();
                    photos.clear();
                  },
                  child: const Text('Terminer'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProblemTile extends StatelessWidget {
  final String title;
  final ProblemSummary summary;

  const _ProblemTile({required this.title, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text('Score : ${summary.score}'),
        trailing: Text(
          _levelLabel(summary.level),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}