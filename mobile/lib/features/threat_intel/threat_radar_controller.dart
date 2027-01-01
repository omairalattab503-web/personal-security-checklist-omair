import 'package:flutter/foundation.dart';

import 'threat_content_cache.dart';
import 'threat_intel_models.dart';
import 'threat_intelligence_repository.dart';
import 'threat_personalization_service.dart';

/// State manager for **Phase 5 — Cyber Threat Radar (رادار التهديدات الرقمية)**.
///
/// Architectural guarantees:
/// - Offline-first: immediately loads bundled/cached content.
/// - Never replaces valid cache with an empty feed after failed refresh.
/// - Explicitly does NOT modify My Security Score or Gamification XP.
class ThreatRadarController extends ChangeNotifier {
  ThreatRadarController({ThreatIntelligenceRepository? repository})
      : _repository = repository ?? ThreatIntelligenceRepository();

  final ThreatIntelligenceRepository _repository;

  bool _initialized = false;
  ThreatSyncStatus _syncStatus = ThreatSyncStatus.idle;
  ThreatManifest _manifest = ThreatManifest(
    schemaVersion: 1,
    manifestVersion: 1,
    generatedAt: DateTime.utc(2026, 12, 31),
    contentSha256: '',
    alerts: const [],
  );
  ThreatCacheSnapshot _snapshot = const ThreatCacheSnapshot();
  List<RejectedAlertRecord> _rejectedRecords = const [];

  String _searchQuery = '';
  ThreatCategory? _categoryFilter;
  ThreatSeverity? _severityFilter;
  String? _platformFilter;
  ThreatRelevance? _relevanceFilter;
  bool _unreadOnly = false;
  bool _savedOnly = false;

  bool get initialized => _initialized;
  ThreatSyncStatus get syncStatus => _syncStatus;
  ThreatManifest get manifest => _manifest;
  List<ThreatAlert> get allAlerts => _manifest.alerts;
  List<RejectedAlertRecord> get rejectedRecords => List.unmodifiable(_rejectedRecords);
  DateTime? get lastSyncedAt => _snapshot.lastSyncedAt;
  bool get isCacheStale => _snapshot.isStale;
  Set<String> get bookmarkedIds => Set.unmodifiable(_snapshot.bookmarkedIds);
  Set<String> get readIds => Set.unmodifiable(_snapshot.readIds);
  ThreatPersonalizationPrefs get personalization => _snapshot.personalization;
  SecurityNotificationPrefs get notificationPrefs => _snapshot.notificationPrefs;

  String get searchQuery => _searchQuery;
  ThreatCategory? get categoryFilter => _categoryFilter;
  ThreatSeverity? get severityFilter => _severityFilter;
  String? get platformFilter => _platformFilter;
  ThreatRelevance? get relevanceFilter => _relevanceFilter;
  bool get unreadOnly => _unreadOnly;
  bool get savedOnly => _savedOnly;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _categoryFilter != null ||
      _severityFilter != null ||
      _platformFilter != null ||
      _relevanceFilter != null ||
      _unreadOnly ||
      _savedOnly;

  bool isBookmarked(String id) => _snapshot.bookmarkedIds.contains(id);
  bool isRead(String id) => _snapshot.readIds.contains(id);

  ThreatRelevance relevanceFor(ThreatAlert alert) =>
      ThreatPersonalizationService.computeRelevance(alert, _snapshot.personalization);

  /// Alerts ordered by personal relevance, severity, and publication date.
  List<ThreatAlert> get prioritizedAlerts {
    final items = [..._manifest.alerts];
    items.sort((a, b) {
      final relCmp = relevanceFor(b).rank.compareTo(relevanceFor(a).rank);
      if (relCmp != 0) return relCmp;
      final sevCmp = b.severity.rank.compareTo(a.severity.rank);
      if (sevCmp != 0) return sevCmp;
      return b.publishedAt.compareTo(a.publishedAt);
    });
    return items;
  }

  ThreatAlert? get featuredAlert {
    final ordered = prioritizedAlerts.where((a) => !a.isExpired).toList();
    if (ordered.isNotEmpty) return ordered.first;
    return prioritizedAlerts.isEmpty ? null : prioritizedAlerts.first;
  }

  List<ThreatAlert> filteredAlerts({required bool isAr}) {
    final q = _searchQuery.trim().toLowerCase();
    return prioritizedAlerts.where((a) {
      if (_categoryFilter != null && a.category != _categoryFilter) return false;
      if (_severityFilter != null && a.severity != _severityFilter) return false;
      if (_platformFilter != null &&
          !a.affectedPlatforms.any((p) => p.toLowerCase() == _platformFilter!.toLowerCase())) {
        return false;
      }
      if (_relevanceFilter != null && relevanceFor(a) != _relevanceFilter) return false;
      if (_unreadOnly && isRead(a.id)) return false;
      if (_savedOnly && !isBookmarked(a.id)) return false;
      if (q.isNotEmpty) {
        final haystack = [
          a.titleAr,
          a.titleEn,
          a.summaryAr,
          a.summaryEn,
          a.sourceOrg,
          a.category.id,
          ...a.affectedPlatforms,
          ...a.affectedProducts,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  /// Actual count of published alerts per category (drives the Radar visualization).
  Map<ThreatCategory, int> get categoryCounts {
    final counts = <ThreatCategory, int>{};
    for (final a in _manifest.alerts) {
      if (a.isExpired) continue;
      counts[a.category] = (counts[a.category] ?? 0) + 1;
    }
    return counts;
  }

  /// Highest severity among active published alerts in a category.
  ThreatSeverity? maxSeverityForCategory(ThreatCategory category) {
    ThreatSeverity? max;
    for (final a in _manifest.alerts) {
      if (a.isExpired || a.category != category) continue;
      if (max == null || a.severity.rank > max.rank) {
        max = a.severity;
      }
    }
    return max;
  }

  /// In-app Security Notification Inbox filtered by the user's preferences.
  List<ThreatAlert> get notificationInboxAlerts {
    final np = _snapshot.notificationPrefs;
    if (!np.enabled) return const [];
    return prioritizedAlerts.where((a) {
      if (a.isExpired) return false;
      if (np.importantOnly && !a.isHighPriority) return false;
      if (np.enabledCategories.isNotEmpty && !np.enabledCategories.contains(a.category.id)) {
        return false;
      }
      if (np.enabledPlatforms.isNotEmpty &&
          !a.affectedPlatforms.any((p) => np.enabledPlatforms.contains(p.toLowerCase()))) {
        return false;
      }
      return true;
    }).toList();
  }

  int get unreadNotificationCount =>
      notificationInboxAlerts.where((a) => !isRead(a.id)).length;

  Future<void> init({DateTime? now}) async {
    _syncStatus = ThreatSyncStatus.loading;
    notifyListeners();
    try {
      final (manifest, snapshot) = await _repository.loadInitial(now: now);
      _manifest = manifest;
      _snapshot = snapshot;
      _syncStatus = ThreatSyncStatus.idle;
    } catch (_) {
      _syncStatus = ThreatSyncStatus.error;
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> refresh({DateTime? now}) async {
    if (_syncStatus == ThreatSyncStatus.refreshing) return;
    _syncStatus = ThreatSyncStatus.refreshing;
    notifyListeners();

    final res = await _repository.refresh(
      currentManifest: _manifest,
      currentSnapshot: _snapshot,
      now: now,
    );
    _manifest = res.manifest;
    _rejectedRecords = res.rejected;
    if (res.cacheSnapshot != null) {
      _snapshot = res.cacheSnapshot!;
    }
    _syncStatus = res.status;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(ThreatCategory? category) {
    _categoryFilter = _categoryFilter == category ? null : category;
    notifyListeners();
  }

  void setSeverityFilter(ThreatSeverity? severity) {
    _severityFilter = _severityFilter == severity ? null : severity;
    notifyListeners();
  }

  void setPlatformFilter(String? platform) {
    _platformFilter = _platformFilter == platform ? null : platform;
    notifyListeners();
  }

  void setRelevanceFilter(ThreatRelevance? relevance) {
    _relevanceFilter = _relevanceFilter == relevance ? null : relevance;
    notifyListeners();
  }

  void setUnreadOnly(bool value) {
    _unreadOnly = value;
    notifyListeners();
  }

  void setSavedOnly(bool value) {
    _savedOnly = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _categoryFilter = null;
    _severityFilter = null;
    _platformFilter = null;
    _relevanceFilter = null;
    _unreadOnly = false;
    _savedOnly = false;
    notifyListeners();
  }

  Future<void> toggleBookmark(String alertId) async {
    final next = {..._snapshot.bookmarkedIds};
    if (!next.remove(alertId)) {
      next.add(alertId);
    }
    _snapshot = ThreatCacheSnapshot(
      cachedManifestJson: _snapshot.cachedManifestJson,
      manifestVersion: _snapshot.manifestVersion,
      etag: _snapshot.etag,
      lastModified: _snapshot.lastModified,
      lastSyncedAt: _snapshot.lastSyncedAt,
      bookmarkedIds: next,
      readIds: _snapshot.readIds,
      personalization: _snapshot.personalization,
      notificationPrefs: _snapshot.notificationPrefs,
    );
    notifyListeners();
    await _repository.saveBookmarks(next);
    onUserThreatStateChanged?.call();
  }

  Future<void> setRead(String alertId, {bool read = true}) async {
    final next = {..._snapshot.readIds};
    if (read) {
      if (!next.add(alertId)) return;
    } else {
      if (!next.remove(alertId)) return;
    }
    _snapshot = ThreatCacheSnapshot(
      cachedManifestJson: _snapshot.cachedManifestJson,
      manifestVersion: _snapshot.manifestVersion,
      etag: _snapshot.etag,
      lastModified: _snapshot.lastModified,
      lastSyncedAt: _snapshot.lastSyncedAt,
      bookmarkedIds: _snapshot.bookmarkedIds,
      readIds: next,
      personalization: _snapshot.personalization,
      notificationPrefs: _snapshot.notificationPrefs,
    );
    notifyListeners();
    await _repository.saveReadIds(next);
    onUserThreatStateChanged?.call();
  }

  Future<void> markAllInboxRead() async {
    final next = {..._snapshot.readIds};
    for (final a in notificationInboxAlerts) {
      next.add(a.id);
    }
    _snapshot = ThreatCacheSnapshot(
      cachedManifestJson: _snapshot.cachedManifestJson,
      manifestVersion: _snapshot.manifestVersion,
      etag: _snapshot.etag,
      lastModified: _snapshot.lastModified,
      lastSyncedAt: _snapshot.lastSyncedAt,
      bookmarkedIds: _snapshot.bookmarkedIds,
      readIds: next,
      personalization: _snapshot.personalization,
      notificationPrefs: _snapshot.notificationPrefs,
    );
    notifyListeners();
    await _repository.saveReadIds(next);
    onUserThreatStateChanged?.call();
  }

  Future<void> updatePersonalization(ThreatPersonalizationPrefs nextPrefs) async {
    _snapshot = ThreatCacheSnapshot(
      cachedManifestJson: _snapshot.cachedManifestJson,
      manifestVersion: _snapshot.manifestVersion,
      etag: _snapshot.etag,
      lastModified: _snapshot.lastModified,
      lastSyncedAt: _snapshot.lastSyncedAt,
      bookmarkedIds: _snapshot.bookmarkedIds,
      readIds: _snapshot.readIds,
      personalization: nextPrefs,
      notificationPrefs: _snapshot.notificationPrefs,
    );
    notifyListeners();
    await _repository.savePersonalization(nextPrefs);
  }

  Future<void> updateNotificationPrefs(SecurityNotificationPrefs nextPrefs) async {
    _snapshot = ThreatCacheSnapshot(
      cachedManifestJson: _snapshot.cachedManifestJson,
      manifestVersion: _snapshot.manifestVersion,
      etag: _snapshot.etag,
      lastModified: _snapshot.lastModified,
      lastSyncedAt: _snapshot.lastSyncedAt,
      bookmarkedIds: _snapshot.bookmarkedIds,
      readIds: _snapshot.readIds,
      personalization: _snapshot.personalization,
      notificationPrefs: nextPrefs,
    );
    notifyListeners();
    await _repository.saveNotificationPrefs(nextPrefs);
  }

  VoidCallback? onUserThreatStateChanged;

  Future<void> reloadFromScope(String scopePrefix) async {
    _repository.setScopePrefix(scopePrefix);
    final fresh = await _repository.loadCachedSnapshot();
    _snapshot = fresh;
    notifyListeners();
  }

  Future<void> applySyncedUserState({
    required Set<String> bookmarkedIds,
    required Set<String> readIds,
    String? scopePrefix,
  }) async {
    if (scopePrefix != null) _repository.setScopePrefix(scopePrefix);
    _snapshot = ThreatCacheSnapshot(
      cachedManifestJson: _snapshot.cachedManifestJson,
      manifestVersion: _snapshot.manifestVersion,
      etag: _snapshot.etag,
      lastModified: _snapshot.lastModified,
      lastSyncedAt: _snapshot.lastSyncedAt,
      bookmarkedIds: Set<String>.from(bookmarkedIds),
      readIds: Set<String>.from(readIds),
      personalization: _snapshot.personalization,
      notificationPrefs: _snapshot.notificationPrefs,
    );
    await Future.wait([
      _repository.saveBookmarks(bookmarkedIds),
      _repository.saveReadIds(readIds),
    ]);
    notifyListeners();
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }
}
