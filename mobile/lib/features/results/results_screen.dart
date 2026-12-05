import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models/scan_result.dart';
import '../capture/capture_state.dart';
import 'results_format.dart';
import 'scan_controller.dart';
import 'scan_photo_view.dart';
import 'status_message.dart';

CaptureAngle? _angleOf(String apiName) {
  for (final a in CaptureAngle.values) {
    if (a.apiName == apiName) return a;
  }
  return null;
}

/// Résultats de l'analyse : scores, photos annotées, conseils.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(scanControllerProvider).result;
    final photos = ref.watch(capturedPhotosProvider);
    final textTheme = Theme.of(context).textTheme;

    if (result == null) {
      return const Scaffold(body: Center(child: Text('Aucun résultat.')));
    }

    final notice = resultNotice(result);
    final disclaimer =
        result.disclaimer.isEmpty ? kDisclaimerFallback : result.disclaimer;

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
                  Text(
                    'Analyse du ${formatDate(result.createdAt.toLocal())}',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if (notice != null) _NoticeCard(message: notice),
                  if (result.hasScores) ...[
                    _ProblemCard(
                      title: problemLabel('acne'),
                      summary: result.acne!,
                    ),
                    _ProblemCard(
                      title: problemLabel('wrinkles'),
                      summary: result.wrinkles!,
                    ),
                    _ProblemCard(
                      title: problemLabel('spots'),
                      summary: result.spots!,
                    ),
                    if (result.images.isNotEmpty) ...[
                      const _SectionTitle('Vos photos'),
                      for (final image in result.images)
                        _PhotoSection(
                          image: image,
                          path: photos[_angleOf(image.angle)],
                        ),
                    ],
                    if (result.recommendations.isNotEmpty) ...[
                      const _SectionTitle('Nos conseils'),
                      for (final rec in result.recommendations)
                        _RecommendationCard(rec: rec),
                    ],
                  ],
                  const SizedBox(height: 16),
                  Text(disclaimer, style: textTheme.bodyMedium),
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
                    final photosNotifier =
                        ref.read(capturedPhotosProvider.notifier);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    controller.reset();
                    photosNotifier.clear();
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

class _NoticeCard extends StatelessWidget {
  final String message;

  const _NoticeCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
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

class _ProblemCard extends StatelessWidget {
  final String title;
  final ProblemSummary summary;

  const _ProblemCard({required this.title, required this.summary});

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

class _PhotoSection extends StatelessWidget {
  final ScanImage image;
  final String? path;

  const _PhotoSection({required this.image, required this.path});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = _angleOf(image.angle)?.label ?? image.angle;
    final count = image.acneBoxes.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: textTheme.titleMedium),
            if (count > 0)
              Text(
                count == 1 ? '1 zone repérée' : '$count zones repérées',
                style: textTheme.bodyMedium,
              ),
            const SizedBox(height: 8),
            ScanPhotoView(path: path, image: image, label: label),
          ],
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final Recommendation rec;

  const _RecommendationCard({required this.rec});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(problemLabel(rec.problem)),
        subtitle: Text('Niveau : ${levelLabel(rec.level)}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rec.ingredients.isNotEmpty) ...[
            const _BlockTitle('Ingrédients conseillés'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [for (final i in rec.ingredients) Chip(label: Text(i))],
            ),
          ],
          _ListBlock(title: 'Routine du matin', items: rec.morning),
          _ListBlock(title: 'Routine du soir', items: rec.evening),
          _ListBlock(title: 'Conseils', items: rec.advice),
        ],
      ),
    );
  }
}

class _BlockTitle extends StatelessWidget {
  final String title;

  const _BlockTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _ListBlock extends StatelessWidget {
  final String title;
  final List<String> items;

  const _ListBlock({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BlockTitle(title),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text('• $item'),
          ),
      ],
    );
  }
}