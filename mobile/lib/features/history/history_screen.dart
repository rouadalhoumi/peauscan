import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models/scan_result.dart';
import '../results/results_format.dart';
import 'history_controller.dart';
import 'history_detail_screen.dart';
import 'history_entry.dart';
import 'history_format.dart';

/// Liste des analyses passées et évolution des scores.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await askConfirmation(
      context,
      title: "Supprimer tout l'historique ?",
      message:
          'Toutes les analyses enregistrées sur ce téléphone seront supprimées.',
      action: 'Tout supprimer',
    );
    if (ok) await ref.read(historyProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(historyProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          if (entries.isNotEmpty)
            IconButton(
              tooltip: "Supprimer tout l'historique",
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _confirmClear(context, ref),
            ),
        ],
      ),
      body: SafeArea(
        child: entries.isEmpty
            ? const _EmptyHistory()
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _EvolutionCard(entries: entries),
                  const SizedBox(height: 16),
                  Text('Vos analyses', style: textTheme.titleLarge),
                  const SizedBox(height: 8),
                  for (final entry in entries) _EntryCard(entry: entry),
                  const SizedBox(height: 8),
                  Text(
                    'Seuls les résultats sont gardés sur ce téléphone, '
                    'jamais vos photos.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.history, size: 56),
            const SizedBox(height: 16),
            Text(
              'Aucune analyse enregistrée',
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "Vos analyses terminées apparaîtront ici, avec l'évolution "
              'de vos scores.',
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EvolutionCard extends StatelessWidget {
  /// De la plus récente à la plus ancienne.
  final List<HistoryEntry> entries;

  const _EvolutionCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Les 10 dernières analyses, de la plus ancienne à la plus récente.
    final recent = entries.take(10).toList().reversed.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Évolution', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              entries.length < 2
                  ? "Faites une deuxième analyse pour voir l'évolution de "
                      'vos scores.'
                  : 'Variation depuis votre analyse précédente. '
                      'Un score plus bas est meilleur.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            for (final problem in kProblems)
              _TrendRow(problem: problem, entries: entries, recent: recent),
            const SizedBox(height: 8),
            Text(
              'Les scores sont des estimations, pas des mesures médicales.',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendRow extends StatelessWidget {
  final String problem;
  final List<HistoryEntry> entries;
  final List<HistoryEntry> recent;

  const _TrendRow({
    required this.problem,
    required this.entries,
    required this.recent,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final latest = entries.first.summaryOf(problem);
    final change = scoreChange(entries, problem);
    final scores = [for (final e in recent) e.summaryOf(problem).score];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(problemLabel(problem), style: textTheme.titleMedium),
          ),
          SizedBox(
            width: 90,
            height: 36,
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _SparklinePainter(
                  scores: scores,
                  color: levelColor(latest.level),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Score ${latest.score}', style: textTheme.bodyLarge),
                if (change != null) _ChangeText(change: change),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeText extends StatelessWidget {
  final int change;

  const _ChangeText({required this.change});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    if (change < 0) {
      color = const Color(0xFF2E7D32);
      icon = Icons.arrow_downward;
    } else if (change > 0) {
      color = const Color(0xFFB91C1C);
      icon = Icons.arrow_upward;
    } else {
      color = Theme.of(context).colorScheme.onSurfaceVariant;
      icon = Icons.remove;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          changeLabel(change),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// Petite courbe des scores (0 à 100), de la plus ancienne à la plus récente.
class _SparklinePainter extends CustomPainter {
  final List<int> scores;
  final Color color;

  _SparklinePainter({required this.scores, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      axis,
    );
    if (scores.isEmpty) return;

    const pad = 4.0;
    final w = size.width - 2 * pad;
    final h = size.height - 2 * pad;

    Offset point(int i) {
      final x = scores.length == 1
          ? size.width / 2
          : pad + w * i / (scores.length - 1);
      final y = pad + h * (1 - scores[i].clamp(0, 100) / 100);
      return Offset(x, y);
    }

    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < scores.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(point(scores.length - 1), 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.scores != scores || oldDelegate.color != color;
}

class _EntryCard extends ConsumerWidget {
  final HistoryEntry entry;

  const _EntryCard({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => HistoryDetailScreen(entry: entry)),
        ),
        title: Text(formatDateTime(entry.savedAt)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in kProblems)
                _ScorePill(label: problemLabel(p), summary: entry.summaryOf(p)),
            ],
          ),
        ),
        trailing: IconButton(
          tooltip: 'Supprimer cette analyse',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final ok = await askConfirmation(
              context,
              title: 'Supprimer cette analyse ?',
              message: 'Elle sera retirée de votre historique.',
              action: 'Supprimer',
            );
            if (ok) await ref.read(historyProvider.notifier).remove(entry.id);
          },
        ),
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  final String label;
  final ProblemSummary summary;

  const _ScorePill({required this.label, required this.summary});

  @override
  Widget build(BuildContext context) {
    final color = levelColor(summary.level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        '$label ${summary.score}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}