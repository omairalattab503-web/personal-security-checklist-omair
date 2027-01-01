import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'protection_models.dart';
import 'protection_secret_store.dart';

class ProtectionSnapshot {
  const ProtectionSnapshot({
    this.checklistProgress = const {},
    this.scoreHistory = const [],
    this.trustedContact = const TrustedContactConfiguration(),
    this.incidentSessions = const [],
  });

  final Map<String, UserChecklistProgress> checklistProgress;
  final List<SecurityScoreHistoryEntry> scoreHistory;
  final TrustedContactConfiguration trustedContact;
  final List<IncidentSession> incidentSessions;
}

/// Repository separating non-sensitive checklist/score persistence (`SharedPreferences`)
/// from sensitive contact/incident session data (`flutter_secure_storage`).
///
/// Zero key collisions with Phase 1 (`ProgressRepository`) or Phase 2
/// (`GamificationRepository`).
class ProtectionRepository {
  ProtectionRepository({ProtectionSecretStore? secretStore})
      : _secretStore = secretStore ?? FlutterProtectionSecretStore();

  static const int maxHistoryEntries = 60;
  static const int maxIncidentSessions = 30;

  static const _kSchemaVersion = 'nx_protection_schema_v1';
  static const _kChecklist = 'nx_protection_checklist_v1';
  static const _kScoreHistory = 'nx_protection_score_history_v1';

  final ProtectionSecretStore _secretStore;

  Future<ProtectionSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();

    final checklist = <String, UserChecklistProgress>{};
    final rawChecklist = prefs.getString(_kChecklist);
    if (rawChecklist != null && rawChecklist.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawChecklist);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              final parsed =
                  UserChecklistProgress.fromJson(entry.value as Map<String, dynamic>);
              if (parsed.itemId.isNotEmpty) {
                checklist[parsed.itemId] = parsed;
              }
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted cache without crashing.
      }
    }

    final history = <SecurityScoreHistoryEntry>[];
    final rawHistory = prefs.getString(_kScoreHistory);
    if (rawHistory != null && rawHistory.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHistory);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              history.add(SecurityScoreHistoryEntry.fromJson(entry));
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted cache without crashing.
      }
    }

    var contact = const TrustedContactConfiguration();
    final rawContact = await _secretStore.readTrustedContactJson();
    if (rawContact != null && rawContact.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawContact);
        if (decoded is Map<String, dynamic>) {
          contact = TrustedContactConfiguration.fromJson(decoded);
        }
      } catch (_) {
        contact = const TrustedContactConfiguration();
      }
    }

    final sessions = <IncidentSession>[];
    final rawSessions = await _secretStore.readIncidentSessionsJson();
    if (rawSessions != null && rawSessions.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSessions);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              final parsed = IncidentSession.fromJson(entry);
              if (parsed.id.isNotEmpty && parsed.categoryId.isNotEmpty) {
                sessions.add(parsed);
              }
            }
          }
        }
      } catch (_) {
        // Safely ignore corrupted encrypted cache without exposing details.
      }
    }

    return ProtectionSnapshot(
      checklistProgress: checklist,
      scoreHistory: history,
      trustedContact: contact,
      incidentSessions: sessions,
    );
  }

  Future<void> saveChecklist(Map<String, UserChecklistProgress> progress) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setInt(_kSchemaVersion, 1),
      prefs.setString(
        _kChecklist,
        jsonEncode({
          for (final e in progress.entries) e.key: e.value.toJson(),
        }),
      ),
    ]);
  }

  Future<void> saveScoreHistory(List<SecurityScoreHistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final bounded = entries.take(maxHistoryEntries).toList();
    await Future.wait([
      prefs.setInt(_kSchemaVersion, 1),
      prefs.setString(
        _kScoreHistory,
        jsonEncode([for (final e in bounded) e.toJson()]),
      ),
    ]);
  }

  Future<void> saveTrustedContact(TrustedContactConfiguration config) async {
    await _secretStore.writeTrustedContactJson(jsonEncode(config.toJson()));
  }

  Future<void> deleteTrustedContact() async {
    await _secretStore.deleteTrustedContact();
  }

  Future<void> saveIncidentSessions(List<IncidentSession> sessions) async {
    final bounded = sessions.take(maxIncidentSessions).toList();
    await _secretStore.writeIncidentSessionsJson(
      jsonEncode([for (final s in bounded) s.toJson()]),
    );
  }

  Future<void> deleteAllIncidentSessions() async {
    await _secretStore.deleteIncidentSessions();
  }
}
