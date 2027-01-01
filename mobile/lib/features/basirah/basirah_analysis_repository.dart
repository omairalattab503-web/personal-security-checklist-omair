import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/security/local_encrypted_store.dart';
import 'basirah_analysis_models.dart';

class BasirahAnalysisSnapshot {
  const BasirahAnalysisSnapshot({
    this.saveHistoryOptIn = false,
    this.history = const [],
    this.migrationSucceeded = false,
    this.encryptionUnavailable = false,
  });

  final bool saveHistoryOptIn;
  final List<AnalysisHistoryEntry> history;
  final bool migrationSucceeded;
  final bool encryptionUnavailable;
}

/// Optional, encrypted, privacy-first analysis history store (Phase 00.1 — F-04).
///
/// - Defaults `saveHistoryOptIn` to **`false`**.
/// - Encrypts stored entries via AES-256-GCM ([LocalEncryptedStore]) under
///   `nx_basirah_p4_history_enc_v2`.
/// - Never writes plaintext `nx_basirah_p4_history_v1`.
/// - Implements verified idempotent 5-step migration from legacy plaintext.
class BasirahAnalysisRepository {
  BasirahAnalysisRepository({LocalEncryptedStore? encryptedStore})
      : _encryptedStore = encryptedStore ?? LocalEncryptedStore();

  static const int maxEntries = 30;
  static const _kOptIn = 'nx_basirah_p4_history_optin_v1';
  static const encryptedHistoryKey = 'nx_basirah_p4_history_enc_v2';
  static const legacyHistoryKey = 'nx_basirah_p4_history_v1';

  final LocalEncryptedStore _encryptedStore;

  Future<BasirahAnalysisSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final optIn = prefs.getBool(_kOptIn) ?? false;
    var entries = <AnalysisHistoryEntry>[];
    var migrated = false;
    var encryptionUnavailable = false;

    final rawEnc = prefs.getString(encryptedHistoryKey);
    final rawLegacy = prefs.getString(legacyHistoryKey);

    var hasValidEncrypted = false;
    if (rawEnc != null && rawEnc.isNotEmpty) {
      try {
        final decrypted = await _encryptedStore.decryptString(
          recordKey: encryptedHistoryKey,
          envelopeJson: rawEnc,
        );
        final parsed = _parseEntries(decrypted);
        if (parsed != null) {
          entries = parsed;
          hasValidEncrypted = true;
        }
      } on LocalVaultException {
        encryptionUnavailable = true;
      }
    }

    if (rawLegacy != null && rawLegacy.isNotEmpty) {
      final legacyParsed = _parseEntries(rawLegacy);
      if (hasValidEncrypted) {
        // Complete interrupted migration cleanup.
        await prefs.remove(legacyHistoryKey);
        migrated = true;
      } else if (legacyParsed != null) {
        final ok = await _migrateLegacyHistory(prefs, legacyParsed);
        if (ok) {
          entries = legacyParsed;
          migrated = true;
          encryptionUnavailable = false;
        } else {
          // Do not discard legacy data silently if keystore is unavailable.
          entries = legacyParsed;
          encryptionUnavailable = true;
        }
      } else {
        // Corrupt JSON legacy blob — drop safely without crash.
        await prefs.remove(legacyHistoryKey);
      }
    }

    return BasirahAnalysisSnapshot(
      saveHistoryOptIn: optIn,
      history: entries.take(maxEntries).toList(),
      migrationSucceeded: migrated,
      encryptionUnavailable: encryptionUnavailable,
    );
  }

  Future<bool> _migrateLegacyHistory(
    SharedPreferences prefs,
    List<AnalysisHistoryEntry> entries,
  ) async {
    try {
      final bounded = entries.take(maxEntries).toList();
      final encoded = jsonEncode([for (final e in bounded) e.toJson()]);
      final envelope = await _encryptedStore.encryptString(
        recordKey: encryptedHistoryKey,
        plaintext: encoded,
      );
      await prefs.setString(encryptedHistoryKey, envelope);

      final readBack = prefs.getString(encryptedHistoryKey);
      if (readBack == null || readBack.isEmpty) return false;
      final decrypted = await _encryptedStore.decryptString(
        recordKey: encryptedHistoryKey,
        envelopeJson: readBack,
      );
      final verified = _parseEntries(decrypted);
      if (verified == null || verified.length != bounded.length) return false;
      for (var i = 0; i < bounded.length; i++) {
        if (verified[i].id != bounded[i].id) return false;
      }

      await prefs.remove(legacyHistoryKey);
      return true;
    } catch (_) {
      return false;
    }
  }

  List<AnalysisHistoryEntry>? _parseEntries(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      final entries = <AnalysisHistoryEntry>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final parsed = AnalysisHistoryEntry.fromJson(item);
          if (parsed.id.isNotEmpty) entries.add(parsed);
        }
      }
      return entries.take(maxEntries).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveOptIn(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOptIn, enabled);
  }

  Future<void> saveHistory(List<AnalysisHistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final bounded = entries.take(maxEntries).toList();
    if (bounded.isEmpty) {
      await clearHistory();
      return;
    }
    final encoded = jsonEncode([for (final e in bounded) e.toJson()]);
    final envelope = await _encryptedStore.encryptString(
      recordKey: encryptedHistoryKey,
      plaintext: encoded,
    );
    await prefs.setString(encryptedHistoryKey, envelope);
    await prefs.remove(legacyHistoryKey);
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(encryptedHistoryKey);
    await prefs.remove(legacyHistoryKey);
  }
}
