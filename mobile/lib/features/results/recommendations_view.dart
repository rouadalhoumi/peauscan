import 'package:flutter/material.dart';

import '../../core/api/models/scan_result.dart';
import '../../core/theme/glass_card.dart';
import 'results_format.dart';

/// Conseils du serveur : bandeau « dermatologue », une carte par élément,
/// puis les notes de sécurité. Ne montre rien si la liste est vide.
class RecommendationsSection extends StatelessWidget {
  final List<Recommendation> recommendations;
  final List<String> safetyNotes;

  const RecommendationsSection({
    super.key,
    required this.recommendations,
    required this.safetyNotes,
  });

  @override
  Widget build(BuildContext context) {
    if (recommendations.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final professional = [
      for (final r in recommendations)
        if (r.seeProfessional) problemLabel(r.problem),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Semantics(
            header: true,
            child: Text('Nos conseils', style: textTheme.titleLarge),
          ),
        ),
        if (professional.isNotEmpty) ...[
          _ProfessionalBanner(problems: professional),
          const SizedBox(height: 8),
        ],
        for (final rec in recommendations) RecommendationCard(rec: rec),
        if (safetyNotes.isNotEmpty) ...[
          const SizedBox(height: 8),
          _SafetyNotesCard(notes: safetyNotes),
        ],
      ],
    );
  }
}

class RecommendationCard extends StatelessWidget {
  final Recommendation rec;

  const RecommendationCard({super.key, required this.rec});

  @override
  Widget build(BuildContext context) {
    final level = rec.level;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(problemLabel(rec.problem)),
        subtitle: level == null ? null : Text('Niveau : ${levelLabel(level)}'),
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

class _ProfessionalBanner extends StatelessWidget {
  final List<String> problems;

  const _ProfessionalBanner({required this.problems});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final list = problems.join(', ');
    return GlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.medical_services_outlined,
            color: levelColor(Level.moderate),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Consultez un dermatologue',
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '$list : un avis médical est recommandé en complément de ces conseils.',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyNotesCard extends StatelessWidget {
  final List<String> notes;

  const _SafetyNotesCard({required this.notes});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text("Précautions d'usage", style: textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $note', style: textTheme.bodyMedium),
            ),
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