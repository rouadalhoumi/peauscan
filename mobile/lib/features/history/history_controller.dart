import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/models/scan_result.dart';
import '../../core/storage/preferences.dart';
import 'history_entry.dart';

const kHistoryKey = 'scan_history_v1';
const kHistoryMaxEntries = 100;

/// Lecture et écriture de l'historique dans SharedPreferences (un seul JSON).
class HistoryStore {
  final SharedPreferences _prefs;

  const HistoryStore(this._prefs);

  /// Renvoie les analyses, de la plus récente à la plus ancienne.
  /// Des données illisibles donnent une liste vide, jamais un plantage.
  List<HistoryEntry> load() {
    final raw = _prefs.getString(kHistoryKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final entries = <HistoryEntry>[];
      for (final item in list) {
        try {
          entries.add(HistoryEntry.fromJson(item as Map<String, dynamic>));
        } catch (_) {
          // Entrée illisible : on l'ignore, les autres restent disponibles.
        }
      }
      entries.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      return entries;
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<HistoryEntry> entries) async {
    final json = jsonEncode([for (final e in entries) e.toJson()]);
    await _prefs.setString(kHistoryKey, json);
  }
}

class HistoryController extends Notifier<List<HistoryEntry>> {
  HistoryStore get _store => HistoryStore(ref.read(sharedPreferencesProvider));

  @override
  List<HistoryEntry> build() => _store.load();

  /// Enregistre une analyse. Sans scores (normal ou incertain) : rien à faire.
  Future<void> add(ScanResult result, {DateTime? now}) async {
    final entry = HistoryEntry.tryFromResult(result, now: now);
    if (entry == null) return;
    final updated = [entry, ...state]
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    final kept = updated.length > kHistoryMaxEntries
        ? updated.sublist(0, kHistoryMaxEntries)
        : updated;
    await _store.save(kept);
    state = kept;
  }

  Future<void> remove(String id) async {
    final updated = [
      for (final e in state)
        if (e.id != id) e,
    ];
    await _store.save(updated);
    state = updated;
  }

  Future<void> clear() async {
    await _store.save(const []);
    state = const [];
  }
}

final historyProvider =
    NotifierProvider<HistoryController, List<HistoryEntry>>(
  HistoryController.new,
);