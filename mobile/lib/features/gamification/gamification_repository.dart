import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'gamification_models.dart';

class GamificationSnapshot {
  const GamificationSnapshot({
    this.totalXp = 0,
    this.awardedEventIds = const {},
    this.transactions = const [],
    this.achievements = const {},
    this.dailyResults = const {},
    this.lastLessonId,
  });

  final int totalXp;
  final Set<String> awardedEventIds;
  final List<XpTransaction> transactions;
  final Map<String, UserAchievement> achievements;
  final Map<String, DailyChallengeResult> dailyResults;
  final String? lastLessonId;
}

/// Persistent local store for Phase 2 XP ledger, achievements, and daily challenges.
///
/// Uses `SharedPreferences` cleanly with strict bounds and safe JSON parsing so
/// upgrades preserve existing Phase 1 user data without risk of crashes.
class GamificationRepository {
  GamificationRepository({String scopePrefix = ''}) : _scopePrefix = scopePrefix;

  String _scopePrefix;
  String get scopePrefix => _scopePrefix;
  void setScopePrefix(String prefix) => _scopePrefix = prefix;
  String _k(String base) => _scopePrefix.isEmpty ? base : '$_scopePrefix$base';

  static const int maxStoredTransactions = 200;

  static const _kSchemaVersion = 'nx_gamification_schema_v1';
  static const _kTotalXp = 'nx_xp_total_v1';
  static const _kAwardedEvents = 'nx_xp_events_v1';
  static const _kTransactions = 'nx_xp_ledger_v1';
  static const _kAchievements = 'nx_achievements_v1';
  static const _kDailyResults = 'nx_daily_results_v1';
  static const _kLastLessonId = 'nx_last_lesson_id_v1';

  Future<GamificationSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final totalXp = prefs.getInt(_k(_kTotalXp)) ?? 0;
    final awardedEvents = (prefs.getStringList(_k(_kAwardedEvents)) ?? const []).toSet();

    final transactions = <XpTransaction>[];
    final rawTx = prefs.getString(_k(_kTransactions));
    if (rawTx != null && rawTx.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTx);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              final tx = XpTransaction.fromJson(entry);
              if (tx.eventId.isNotEmpty) transactions.add(tx);
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted ledger cache.
      }
    }

    final achievements = <String, UserAchievement>{};
    final rawAch = prefs.getString(_k(_kAchievements));
    if (rawAch != null && rawAch.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawAch);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              final parsed = UserAchievement.fromJson(entry.value as Map<String, dynamic>);
              if (parsed.achievementId.isNotEmpty) {
                achievements[parsed.achievementId] = parsed;
              }
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted badges cache.
      }
    }

    final dailyResults = <String, DailyChallengeResult>{};
    final rawDaily = prefs.getString(_k(_kDailyResults));
    if (rawDaily != null && rawDaily.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDaily);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              final parsed = DailyChallengeResult.fromJson(entry.value as Map<String, dynamic>);
              if (parsed.dateKey.isNotEmpty) {
                dailyResults[parsed.dateKey] = parsed;
              }
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted daily results cache.
      }
    }

    return GamificationSnapshot(
      totalXp: totalXp < 0 ? 0 : totalXp,
      awardedEventIds: awardedEvents,
      transactions: transactions,
      achievements: achievements,
      dailyResults: dailyResults,
      lastLessonId: prefs.getString(_k(_kLastLessonId)),
    );
  }

  Future<void> save(GamificationSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    final boundedTx = snapshot.transactions.take(maxStoredTransactions).toList();
    await Future.wait([
      prefs.setInt(_k(_kSchemaVersion), 1),
      prefs.setInt(_k(_kTotalXp), snapshot.totalXp),
      prefs.setStringList(_k(_kAwardedEvents), snapshot.awardedEventIds.toList()..sort()),
      prefs.setString(
        _k(_kTransactions),
        jsonEncode([for (final t in boundedTx) t.toJson()]),
      ),
      prefs.setString(
        _k(_kAchievements),
        jsonEncode({
          for (final e in snapshot.achievements.entries) e.key: e.value.toJson(),
        }),
      ),
      prefs.setString(
        _k(_kDailyResults),
        jsonEncode({
          for (final e in snapshot.dailyResults.entries) e.key: e.value.toJson(),
        }),
      ),
      if (snapshot.lastLessonId != null && snapshot.lastLessonId!.isNotEmpty)
        prefs.setString(_k(_kLastLessonId), snapshot.lastLessonId!)
      else
        prefs.remove(_k(_kLastLessonId)),
    ]);
  }
}
