import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_screen.dart';
import 'capture_state.dart';

/// Relecture des 3 photos, avec possibilité de reprendre chacune.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  void _retake(BuildContext context, CaptureAngle angle) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CaptureScreen(onlyAngle: angle)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(capturedPhotosProvider);
    final complete = CaptureAngle.values.every(photos.containsKey);

    return Scaffold(
      appBar: AppBar(title: const Text('Vérifiez vos photos')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),

                children: [
                  for (final angle in CaptureAngle.values)
                    _PhotoCard(
                      angle: angle,
                      path: photos[angle],
                      onRetake: () => _retake(context, angle),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  FilledButton(
                    onPressed: complete
                        ? () {
                            // L'envoi à l'API sera branché à l'étape 5.
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "L'envoi des photos sera ajouté à l'étape 5.",
                                ),
                              ),
                            );
                          }
                        : null,
                    child: const Text('Continuer'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const CaptureScreen()),

                    ),
                    child: const Text('Tout recommencer'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final CaptureAngle angle;
  final String? path;
  final VoidCallback onRetake;

  const _PhotoCard({
    required this.angle,
    required this.path,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: Column(

        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (path != null)
            Image.file(
              File(path!),
              height: 260,
              fit: BoxFit.cover,
              semanticLabel: 'Photo : ${angle.label}',
            )
          else
            const SizedBox(
              height: 260,
              child: Center(child: Text('Photo manquante')),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(child: Text(angle.label, style: textTheme.titleLarge)),
                TextButton.icon(
                  onPressed: onRetake,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reprendre'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
