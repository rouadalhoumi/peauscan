import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models/scan_result.dart';
import '../../core/theme/app_background.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/glass_card.dart';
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

/// Les anneaux de scores sont montrés si l'analyse est conclusive (ok), ou
/// si elle est « normale » et que le serveur a quand même envoyé les 3 scores.
bool _canShowRings(ScanResult r) =>
    r.hasScores ||
    (r.status == ResultStatus.normal &&
        r.acne != null &&
        r.wrinkles != null &&
        r.spots != null);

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
    final topInset = MediaQuery.of(context).padding.top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Résultats'),
        automaticallyImplyLeading: false,
      ),
      body: AppBackground(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 16),
                  children: [
                    Text(
                      'Analyse du ${formatDate(result.createdAt.toLocal())}',
                      style: textTheme.titleMedium
                          ?.copyWith(color: AppTheme.inkSoft),
                    ),
                    const SizedBox(height: 12),
                    if (notice != null) ...[
                      _NoticeCard(message: notice),
                      const SizedBox(height: 12),
                    ],
                    if (_canShowRings(result)) _ScoresCard(result: result),
                    if (result.hasScores) ...[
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
                    Text(
                      disclaimer,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppTheme.inkSoft),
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
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final String message;

  const _NoticeCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppTheme.inkSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _Entry {
  final String title;
  final ProblemSummary summary;

  const _Entry(this.title, this.summary);
}

/// Les trois anneaux de scores, puis le détail (boutons, surface) s'il existe.
class _ScoresCard extends StatelessWidget {
  final ScanResult result;

  const _ScoresCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final entries = [
      _Entry(problemLabel('acne'), result.acne!),
      _Entry(problemLabel('wrinkles'), result.wrinkles!),
      _Entry(problemLabel('spots'), result.spots!),
    ];
    final details = <Widget>[
      for (final e in entries)
        if (problemDetail(e.summary).isNotEmpty)
          _DetailRow(label: e.title, detail: problemDetail(e.summary)),
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Vos scores', style: textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            "Estimations sur 100 : plus le score est bas, mieux c'est.",
            style: textTheme.bodyMedium?.copyWith(color: AppTheme.inkSoft),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in entries)
                Expanded(child: _ScoreRing(title: e.title, summary: e.summary)),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            ...details,
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String detail;

  const _DetailRow({required this.label, required this.detail});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style:
                  textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(detail, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  final String title;
  final ProblemSummary summary;

  const _ScoreRing({required this.title, required this.summary});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = levelColor(summary.level);
    final fraction = (summary.score / 100).clamp(0.0, 1.0).toDouble();

    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '$title : score ${summary.score} sur 100, niveau ${levelLabel(summary.level)}',
      child: Column(
        children: [
          SizedBox(
            width: 88,
            height: 88,
            child: CustomPaint(
              painter: _RingPainter(
                value: fraction,
                color: color,
                track: color.withAlpha(45),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${summary.score}',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      '/100',
                      style: textTheme.bodySmall
                          ?.copyWith(color: AppTheme.inkSoft),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style:
                textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          _LevelChip(level: summary.level),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;

  const _RingPainter({
    required this.value,
    required this.color,
    required this.track,
  });

  static const double _stroke = 9;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - _stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = track,
    );

    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * value,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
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
        color: const Color(0xB3FFFFFF),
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