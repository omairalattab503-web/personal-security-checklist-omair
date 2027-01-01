import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'basirah_analysis_models.dart';

class BasirahAnalysisSnapshot {
  const BasirahAnalysisSnapshot({
    this.saveHistoryOptIn = false,
    this.history = const [],
  });

  final bool saveHistoryOptIn;
  final List<AnalysisHistoryEntry> history;
}

/// Optional, privacy-first analysis history store.
///
/// Defaults `saveHistoryOptIn` to **`false`**.
/// Never stores raw submitted messages, screenshots, or API keys.
/// Zero key collisions with Phase 1–3 repositories.
class BasirahAnalysisRepository {
  static const int maxEntries = 30;
  static const _kOptIn = 'nx_basirah_p4_history_optin_v1';
  static const _kHistory = 'nx_basirah_p4_history_v1';

  Future<BasirahAnalysisSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final optIn = prefs.getBool(_kOptIn) ?? false;
    final entries = <AnalysisHistoryEntry>[];
    final raw = prefs.getString(_kHistory);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final parsed = AnalysisHistoryEntry.fromJson(item);
              if (parsed.id.isNotEmpty) entries.add(parsed);
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted cache.
      }
    }
    return BasirahAnalysisSnapshot(
      saveHistoryOptIn: optIn,
      history: entries.take(maxEntries).toList(),
    );
  }

  Future<void> saveOptIn(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOptIn, enabled);
  }

  Future<void> saveHistory(List<AnalysisHistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final bounded = entries.take(maxEntries).toList();
    await prefs.setString(
      _kHistory,
      jsonEncode([for (final e in bounded) e.toJson()]),
    );
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistory);
  }
}
