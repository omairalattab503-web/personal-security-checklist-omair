import 'package:flutter/services.dart';

import 'threat_content_cache.dart';
import 'threat_content_service.dart';
import 'threat_content_validator.dart';
import 'threat_intel_models.dart';

typedef AssetStringLoader = Future<String> Function(String path);

class ThreatSyncResult {
  const ThreatSyncResult({
    required this.status,
    required this.manifest,
    this.rejected = const [],
    this.cacheSnapshot,
  });

  final ThreatSyncStatus status;
  final ThreatManifest manifest;
  final List<RejectedAlertRecord> rejected;
  final ThreatCacheSnapshot? cacheSnapshot;
}

/// Offline-first repository combining bundled JSON manifest, verified
/// last-known-good local cache, and hardened remote HTTPS refresh.
class ThreatIntelligenceRepository {
  ThreatIntelligenceRepository({
    ThreatContentService? service,
    ThreatContentCache? cache,
    AssetStringLoader? assetLoader,
  })  : _service = service ?? ThreatContentService(),
        _cache = cache ?? ThreatContentCache(),
        _assetLoader = assetLoader ?? rootBundle.loadString;

  static const String bundledAssetPath = 'assets/data/threat_intel_manifest.json';

  final ThreatContentService _service;
  final ThreatContentCache _cache;
  final AssetStringLoader _assetLoader;

  void setScopePrefix(String prefix) => _cache.setScopePrefix(prefix);
  Future<ThreatCacheSnapshot> loadCachedSnapshot() => _cache.load();

  Future<(ThreatManifest, ThreatCacheSnapshot)> loadInitial({DateTime? now}) async {
    final snapshot = await _cache.load();
    final bundledRaw = await _assetLoader(bundledAssetPath);
    final bundledResult = ThreatContentValidator.validateManifestJson(
      bundledRaw,
      isFromRemote: false,
      now: now,
    );
    final bundledManifest = bundledResult.manifest ??
        ThreatManifest(
          schemaVersion: 1,
          manifestVersion: 1,
          generatedAt: DateTime.utc(2026, 12, 31),
          contentSha256: '',
          alerts: const [],
        );

    final cachedRaw = snapshot.cachedManifestJson;
    if (cachedRaw != null && cachedRaw.isNotEmpty) {
      final cachedResult = ThreatContentValidator.validateManifestJson(
        cachedRaw,
        minManifestVersion: bundledManifest.manifestVersion,
        isFromRemote: true,
        now: now,
      );
      if (cachedResult.isValid &&
          cachedResult.manifest!.manifestVersion >= bundledManifest.manifestVersion) {
        return (cachedResult.manifest!, snapshot);
      }
    }

    return (bundledManifest, snapshot);
  }

  Future<ThreatSyncResult> refresh({
    required ThreatManifest currentManifest,
    required ThreatCacheSnapshot currentSnapshot,
    DateTime? now,
  }) async {
    final resp = await _service.fetchManifest(
      etag: currentSnapshot.etag,
      lastModified: currentSnapshot.lastModified,
    );

    final clock = (now ?? DateTime.now()).toUtc();

    switch (resp.outcome) {
      case RemoteFetchOutcome.notModified:
        await _cache.saveLastSyncedAt(clock);
        final updatedSnapshot = await _cache.load();
        return ThreatSyncResult(
          status: ThreatSyncStatus.upToDate,
          manifest: currentManifest,
          cacheSnapshot: updatedSnapshot,
        );

      case RemoteFetchOutcome.ok:
        final body = resp.body ?? '';
        final validation = ThreatContentValidator.validateManifestJson(
          body,
          minManifestVersion: currentManifest.manifestVersion,
          isFromRemote: true,
          now: clock,
        );
        if (!validation.isValid) {
          // Never overwrite valid cache with invalid content.
          return ThreatSyncResult(
            status: ThreatSyncStatus.invalidContent,
            manifest: currentManifest,
            rejected: validation.rejected,
            cacheSnapshot: currentSnapshot,
          );
        }
        final nextManifest = validation.manifest!;
        await _cache.saveManifest(
          rawJson: body,
          manifestVersion: nextManifest.manifestVersion,
          etag: resp.etag,
          lastModified: resp.lastModified,
          syncedAt: clock,
        );
        final updatedSnapshot = await _cache.load();
        return ThreatSyncResult(
          status: validation.hasPartialRejections
              ? ThreatSyncStatus.partialFailure
              : ThreatSyncStatus.upToDate,
          manifest: nextManifest,
          rejected: validation.rejected,
          cacheSnapshot: updatedSnapshot,
        );

      case RemoteFetchOutcome.offlineOrNetworkError:
        return ThreatSyncResult(
          status: ThreatSyncStatus.offline,
          manifest: currentManifest,
          cacheSnapshot: currentSnapshot,
        );

      case RemoteFetchOutcome.timeout:
      case RemoteFetchOutcome.httpError:
      case RemoteFetchOutcome.oversized:
      case RemoteFetchOutcome.untrustedOrRedirectBlocked:
        return ThreatSyncResult(
          status: ThreatSyncStatus.error,
          manifest: currentManifest,
          cacheSnapshot: currentSnapshot,
        );
    }
  }

  Future<void> saveBookmarks(Set<String> ids) => _cache.saveBookmarks(ids);
  Future<void> saveReadIds(Set<String> ids) => _cache.saveReadIds(ids);
  Future<void> savePersonalization(ThreatPersonalizationPrefs value) =>
      _cache.savePersonalization(value);
  Future<void> saveNotificationPrefs(SecurityNotificationPrefs value) =>
      _cache.saveNotificationPrefs(value);

  void dispose() => _service.dispose();
}
