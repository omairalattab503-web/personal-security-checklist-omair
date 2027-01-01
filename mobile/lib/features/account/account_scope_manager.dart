import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Isolates local Tier 2 `SharedPreferences` keys between Guest and signed-in
/// accounts so Account A can never read Account B's progress on shared devices.
///
/// Backward-Compatibility Guarantee:
/// - **Guest scope** (`guest`) keeps **unprefixed legacy keys** (`nx_completed_v1`,
///   `nx_skin_v2`, etc.) so every existing `mobile-v1.0.53` user upgrades with
///   zero data loss and zero forced migration.
/// - **Signed-in scope** (`acct_<sha256_12(uid)>_`) prefixes every Tier 2 key.
/// - **Tier 1 sensitive keys** (`BASIRAH`, `API keys`, `Cyber SOS`, `trusted contact`,
///   `DEK`, `biometric lock`) are NEVER managed or uploaded by this class.
class AccountScopeManager {
  static const String activeScopeKey = 'nx_active_account_scope_v1';
  static const String guestScope = 'guest';
  static const String migrationDoneKeyPrefix = 'nx_migration_done_';

  /// Returns a stable, non-PII storage prefix for [uid], or `''` for Guest.
  static String prefixForUid(String? uid) {
    if (uid == null || uid.trim().isEmpty) return '';
    return '${scopeIdForUid(uid)}_';
  }

  /// Returns `'guest'` or `'acct_<12 hex sha256 chars>'` (never exposes raw UID
  /// in local SharedPreferences key names).
  static String scopeIdForUid(String? uid) {
    if (uid == null || uid.trim().isEmpty) return guestScope;
    final digest = sha256.convert(utf8.encode('cyberelle:$uid')).toString();
    return 'acct_${digest.substring(0, 12)}';
  }

  static String scopedKey(String baseKey, {String? scopePrefix}) {
    if (scopePrefix == null || scopePrefix.isEmpty) return baseKey;
    return '$scopePrefix$baseKey';
  }

  Future<String> loadActiveScope() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(activeScopeKey);
    if (raw == null || raw.isEmpty) return guestScope;
    return raw;
  }

  Future<void> setActiveScope(String scopeId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(activeScopeKey, scopeId);
  }

  Future<bool> isMigrationCompleted(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$migrationDoneKeyPrefix${scopeIdForUid(uid)}') ?? false;
  }

  Future<void> markMigrationCompleted(String uid, bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$migrationDoneKeyPrefix${scopeIdForUid(uid)}';
    if (completed) {
      await prefs.setBool(key, true);
    } else {
      await prefs.remove(key);
    }
  }

  /// Removes every local Tier 2 key belonging strictly to [uid]'s account scope.
  /// Never deletes Guest legacy keys or Tier 1 device-only sensitive keys.
  Future<void> wipeAccountScope(String uid) async {
    final prefix = prefixForUid(uid);
    if (prefix.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final keysToRemove = prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
    await prefs.remove('$migrationDoneKeyPrefix${scopeIdForUid(uid)}');
  }
}
