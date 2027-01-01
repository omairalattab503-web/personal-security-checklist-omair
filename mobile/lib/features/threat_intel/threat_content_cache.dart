import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'threat_intel_models.dart';

class ThreatCacheSnapshot {
  const ThreatCacheSnapshot({
    this.cachedManifestJson,
    this.manifestVersion = 0,
    this.etag,
    this.lastModified,
    this.lastSyncedAt,
    this.bookmarkedIds = const {},
    this.readIds = const {},
    this.personalization = const ThreatPersonalizationPrefs(),
    this.notificationPrefs = const SecurityNotificationPrefs(),
  });

  final String? cachedManifestJson;
  final int manifestVersion;
  final String? etag;
  final String? lastModified;
  final DateTime? lastSyncedAt;
  final Set<String> bookmarkedIds;
  final Set<String> readIds;
  final ThreatPersonalizationPrefs personalization;
  final SecurityNotificationPrefs notificationPrefs;

  Duration? get cacheAge =>
      lastSyncedAt == null ? null : DateTime.now().toUtc().difference(lastSyncedAt!);

  bool get isStale => cacheAge != null && cacheAge! > const Duration(days: 7);
}

/// Persists non-sensitive Threat Radar cache, bookmarks, read states,
/// and user-selected personalization/notification preferences locally.
class ThreatContentCache {
  ThreatContentCache({String scopePrefix = ''}) : _scopePrefix = scopePrefix;

  String _scopePrefix;
  String get scopePrefix => _scopePrefix;
  void setScopePrefix(String prefix) => _scopePrefix = prefix;
  String _k(String base) => _scopePrefix.isEmpty ? base : '$_scopePrefix$base';

  static const _kManifestJson = 'p5_threat_manifest_json';
  static const _kManifestVersion = 'p5_threat_manifest_version';
  static const _kEtag = 'p5_threat_etag';
  static const _kLastModified = 'p5_threat_last_modified';
  static const _kLastSyncedAt = 'p5_threat_last_synced_at';
  static const _kBookmarks = 'p5_threat_bookmarks';
  static const _kReadIds = 'p5_threat_read_ids';
  static const _kPersonalization = 'p5_threat_personalization';
  static const _kNotifications = 'p5_threat_notifications';

  Future<ThreatCacheSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final persRaw = prefs.getString(_kPersonalization);
    final notifRaw = prefs.getString(_kNotifications);
    final syncedRaw = prefs.getString(_kLastSyncedAt);

    ThreatPersonalizationPrefs personalization = const ThreatPersonalizationPrefs();
    if (persRaw != null && persRaw.isNotEmpty) {
      try {
        personalization = ThreatPersonalizationPrefs.fromJson(
          jsonDecode(persRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    SecurityNotificationPrefs notificationPrefs = const SecurityNotificationPrefs();
    if (notifRaw != null && notifRaw.isNotEmpty) {
      try {
        notificationPrefs = SecurityNotificationPrefs.fromJson(
          jsonDecode(notifRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    return ThreatCacheSnapshot(
      cachedManifestJson: prefs.getString(_kManifestJson),
      manifestVersion: prefs.getInt(_kManifestVersion) ?? 0,
      etag: prefs.getString(_kEtag),
      lastModified: prefs.getString(_kLastModified),
      lastSyncedAt: syncedRaw == null ? null : DateTime.tryParse(syncedRaw)?.toUtc(),
      bookmarkedIds: (prefs.getStringList(_k(_kBookmarks)) ?? const []).toSet(),
      readIds: (prefs.getStringList(_k(_kReadIds)) ?? const []).toSet(),
      personalization: personalization,
      notificationPrefs: notificationPrefs,
    );
  }

  Future<void> saveManifest({
    required String rawJson,
    required int manifestVersion,
    String? etag,
    String? lastModified,
    required DateTime syncedAt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kManifestJson, rawJson);
    await prefs.setInt(_kManifestVersion, manifestVersion);
    await prefs.setString(_kLastSyncedAt, syncedAt.toUtc().toIso8601String());
    if (etag != null && etag.isNotEmpty) {
      await prefs.setString(_kEtag, etag);
    }
    if (lastModified != null && lastModified.isNotEmpty) {
      await prefs.setString(_kLastModified, lastModified);
    }
  }

  Future<void> saveLastSyncedAt(DateTime syncedAt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSyncedAt, syncedAt.toUtc().toIso8601String());
  }

  Future<void> saveBookmarks(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_k(_kBookmarks), ids.toList()..sort());
  }

  Future<void> saveReadIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_k(_kReadIds), ids.toList()..sort());
  }

  Future<void> savePersonalization(ThreatPersonalizationPrefs value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPersonalization, jsonEncode(value.toJson()));
  }

  Future<void> saveNotificationPrefs(SecurityNotificationPrefs value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNotifications, jsonEncode(value.toJson()));
  }
}
