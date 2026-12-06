import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models/scan_result.dart';
import '../results/recommendations_view.dart';
import '../results/results_format.dart';
import '../results/status_message.dart';
import 'history_controller.dart';
import 'history_entry.dart';
import 'history_format.dart';

/// Détail d'une analyse passée : scores et conseils (sans les photos).
class HistoryDetailScreen extends ConsumerWidget {
  final HistoryEntry entry;

  const HistoryDetailScreen({super.key, required this.entry});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await askConfirmation(
      context,
      title: 'Supprimer cette analyse ?',
      message: 'Elle sera retirée de votre historique.',
      action: 'Supprimer',
    );
    if (!ok) return;
    await ref.read(historyProvider.notifier).remove(entry.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analyse'),
        actions: [
          IconButton(
            tooltip: 'Supprimer cette analyse',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Analyse du ${formatDateTime(entry.savedAt)}',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final p in kProblems)
              _ProblemTile(title: problemLabel(p), summary: entry.summaryOf(p)),
            RecommendationsSection(
              recommendations: entry.recommendations,
              safetyNotes: entry.safetyNotes,
            ),
            const SizedBox(height: 16),
            Text(kDisclaimerFallback, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  final Level level;

  const _LevelChip({required this.level});

  @override
  Widget build(BuildContext context) {
    final color = levelColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        levelLabel(level),
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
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
    final textTheme = Theme.of(context).textTheme;
    final detail = problemDetail(summary);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: textTheme.titleLarge)),
                _LevelChip(level: summary.level),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (summary.score / 100).clamp(0.0, 1.0),
              minHeight: 8,
              color: levelColor(summary.level),
              semanticsLabel: '$title : score ${summary.score}',
            ),
            const SizedBox(height: 8),
            Text('Score : ${summary.score}', style: textTheme.bodyLarge),
            if (detail.isNotEmpty) Text(detail, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
