import 'package:flutter/material.dart';

import '../results/results_format.dart';

/// Date et heure : "29/11/2026 à 19:05".
String formatDateTime(DateTime d) {
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '${formatDate(d)} à $hour:$minute';
}

/// Texte de la variation d'un score : "−6 pts", "+5 pts" ou "stable".
String changeLabel(int change) {
  if (change == 0) return 'stable';
  final sign = change > 0 ? '+' : '−';
  return '$sign${change.abs()} pts';
}

/// Demande une confirmation avant une suppression. Renvoie true si confirmé.
Future<bool> askConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}