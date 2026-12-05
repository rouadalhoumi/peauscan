import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/models/scan_result.dart';
import 'package:peauscan/core/storage/preferences.dart';
import 'package:peauscan/features/history/history_controller.dart';
import 'package:peauscan/features/history/history_entry.dart';
import 'package:peauscan/features/history/history_format.dart';
import 'package:peauscan/features/history/history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

ScanResult _result({int acne = 48, String status = 'ok'}) {
  return ScanResult.fromJson({
    'scan_id': 's1',
    'created_at': '2026-11-29T10:00:00Z',
    'status': status,
    'overall': {
      'acne': {'level': 'moderate', 'score': acne},
      'wrinkles': {'level': 'low', 'score': 22, 'area_pct': 3.4},
      'spots': {'level': 'high', 'score': 71, 'area_pct': 6.8},
    },
    'recommendations': [
      {
        'problem': 'acne',
        'level': 'moderate',
        'ingredients': ['niacinamide'],
        'routine': {
          'morning': ['SPF 50'],
          'evening': ['Nettoyant doux'],
        },
        'advice': ['Évitez de percer les boutons'],
      },
    ],
    'disclaimer': 'x',
  });
}

Future<SharedPreferences> _prefs([Map<String, Object> initial = const {}]) {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

ProviderContainer _container(SharedPreferences prefs) {
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

HistoryEntry _entry(int acne, DateTime when) =>
    HistoryEntry.tryFromResult(_result(acne: acne), now: when)!;

Future<void> _pumpHistory(WidgetTester tester, SharedPreferences prefs) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MaterialApp(home: HistoryScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('une analyse avec scores est enregistrée puis relue', () async {
    final prefs = await _prefs();
    final container = _container(prefs);
    await container
        .read(historyProvider.notifier)
        .add(_result(), now: DateTime(2026, 11, 29, 10, 30));

    final state = container.read(historyProvider);
    expect(state, hasLength(1));
    expect(state.first.acne.score, 48);

    final reloaded = HistoryStore(prefs).load();
    expect(reloaded, hasLength(1));
    expect(reloaded.first.id, state.first.id);
    expect(reloaded.first.savedAt, DateTime(2026, 11, 29, 10, 30));
    expect(
      reloaded.first.recommendations.first.advice.first,
      'Évitez de percer les boutons',
    );
  });

  test("une analyse sans scores n'est pas enregistrée", () async {
    final prefs = await _prefs();
    final container = _container(prefs);
    await container
        .read(historyProvider.notifier)
        .add(_result(status: 'uncertain'));

    expect(container.read(historyProvider), isEmpty);
    expect(prefs.getString(kHistoryKey), isNull);
  });

  test('les analyses sont triées de la plus récente à la plus ancienne',
      () async {
    final prefs = await _prefs();
    final container = _container(prefs);
    final notifier = container.read(historyProvider.notifier);
    await notifier.add(_result(acne: 60), now: DateTime(2026, 11, 1));
    await notifier.add(_result(acne: 50), now: DateTime(2026, 11, 3));
    await notifier.add(_result(acne: 55), now: DateTime(2026, 11, 2));

    final scores = [
      for (final e in container.read(historyProvider)) e.acne.score,
    ];
    expect(scores, [50, 55, 60]);
  });

  test('variation du score et libellé', () {
    final older = _entry(46, DateTime(2026, 11, 1));
    final newer = _entry(40, DateTime(2026, 11, 8));

    expect(scoreChange([newer, older], 'acne'), -6);
    expect(scoreChange([newer, older], 'wrinkles'), 0);
    expect(scoreChange([newer], 'acne'), isNull);
    expect(changeLabel(-6), '−6 pts');
    expect(changeLabel(5), '+5 pts');
    expect(changeLabel(0), 'stable');
  });

  test('on peut supprimer une analyse, puis tout supprimer', () async {
    final prefs = await _prefs();
    final container = _container(prefs);
    final notifier = container.read(historyProvider.notifier);
    await notifier.add(_result(acne: 60), now: DateTime(2026, 11, 1));
    await notifier.add(_result(acne: 50), now: DateTime(2026, 11, 2));

    final newestId = container.read(historyProvider).first.id;
    await notifier.remove(newestId);
    expect(container.read(historyProvider), hasLength(1));
    expect(container.read(historyProvider).first.acne.score, 60);

    await notifier.clear();
    expect(container.read(historyProvider), isEmpty);
    expect(HistoryStore(prefs).load(), isEmpty);
  });

  test("l'historique garde au plus 100 analyses", () async {
    final prefs = await _prefs();
    final container = _container(prefs);
    final notifier = container.read(historyProvider.notifier);
    final start = DateTime(2026, 1, 1);
    for (var i = 0; i <= 100; i++) {
      await notifier.add(_result(acne: i), now: start.add(Duration(minutes: i)));
    }

    final state = container.read(historyProvider);
    expect(state, hasLength(kHistoryMaxEntries));
    expect(state.first.acne.score, 100);
    expect(state.last.acne.score, 1);
  });

  test('des données illisibles ne font pas planter', () async {
    final broken = await _prefs({kHistoryKey: 'pas du json'});
    expect(HistoryStore(broken).load(), isEmpty);

    final good = _entry(48, DateTime(2026, 11, 29)).toJson();
    final partial = await _prefs({
      kHistoryKey: jsonEncode([
        good,
        {'id': 'x'},
      ]),
    });
    expect(HistoryStore(partial).load(), hasLength(1));
  });

  testWidgets("l'historique vide affiche un message", (tester) async {
    final prefs = await _prefs();
    await _pumpHistory(tester, prefs);

    expect(find.text('Aucune analyse enregistrée'), findsOneWidget);
    expect(find.text('Évolution'), findsNothing);
  });

  testWidgets("deux analyses affichent l'évolution", (tester) async {
    final entries = [
      _entry(54, DateTime(2026, 11, 1, 9)),
      _entry(48, DateTime(2026, 11, 8, 9)),
    ];
    final prefs = await _prefs({
      kHistoryKey: jsonEncode([for (final e in entries) e.toJson()]),
    });
    await _pumpHistory(tester, prefs);

    expect(find.text('Évolution'), findsOneWidget);
    expect(find.text('−6 pts'), findsOneWidget);
    expect(find.text('stable'), findsNWidgets(2));
    expect(find.text('08/11/2026 à 09:00'), findsOneWidget);
  });
}