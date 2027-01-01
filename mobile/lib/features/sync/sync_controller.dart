import 'dart:async';

import 'package:flutter/foundation.dart';

import 'cloud_sync_gateway.dart';
import 'cloud_sync_models.dart';

/// Optional, consent-gated Tier 2 synchronization coordinator.
///
/// Guarantees:
/// - **Opt-in only**: never pushes or pulls unless [syncEnabled] is `true`.
/// - **Spark-efficient coalescing**: debounces rapid local edits by 4 seconds.
/// - **Zero Tier 1 access**: never imports or reads BASIRAH, API keys, DEK,
///   Cyber SOS incidents, trusted contacts, or private protection records.
class SyncController extends ChangeNotifier {
  SyncController({
    CloudSyncGateway? gateway,
    this.debounceDuration = const Duration(seconds: 4),
  }) : _gateway = gateway ?? const NoopCloudSyncGateway();

  final CloudSyncGateway _gateway;
  final Duration debounceDuration;

  Timer? _debounceTimer;
  String? _activeUid;
  bool _syncEnabled = false;
  SyncStatus _status = SyncStatus.off;
  DateTime? _lastSyncedAt;
  bool _dirtyPreferences = false;
  bool _dirtyLearning = false;
  bool _dirtyGamification = false;
  bool _disposed = false;

  Future<UserPreferencesDoc> Function()? _readPreferences;
  Future<UserLearningDoc> Function()? _readLearning;
  Future<UserGamificationDoc> Function()? _readGamification;
  Future<UserProfileDoc> Function(String uid, bool syncEnabled)? _readProfile;
  bool Function()? _hasExistingCloudProfile;

  bool get isAvailable => _gateway.isAvailable;
  bool get syncEnabled => _syncEnabled;
  SyncStatus get status => _status;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get hasPendingChanges =>
      _dirtyPreferences || _dirtyLearning || _dirtyGamification;

  CloudSyncGateway get gateway => _gateway;

  void bindLocalReaders({
    required Future<UserProfileDoc> Function(String uid, bool syncEnabled) readProfile,
    required Future<UserPreferencesDoc> Function() readPreferences,
    required Future<UserLearningDoc> Function() readLearning,
    required Future<UserGamificationDoc> Function() readGamification,
    bool Function()? hasExistingCloudProfile,
  }) {
    _readProfile = readProfile;
    _readPreferences = readPreferences;
    _readLearning = readLearning;
    _readGamification = readGamification;
    _hasExistingCloudProfile = hasExistingCloudProfile;
  }

  void configureSession({
    required String? uid,
    required bool syncEnabled,
    DateTime? lastSyncedAt,
  }) {
    _debounceTimer?.cancel();
    _activeUid = uid;
    _syncEnabled = uid != null && syncEnabled && _gateway.isAvailable;
    _lastSyncedAt = lastSyncedAt;
    _dirtyPreferences = false;
    _dirtyLearning = false;
    _dirtyGamification = false;
    _status = _syncEnabled ? SyncStatus.idle : SyncStatus.off;
    _notify();
  }

  Future<void> setSyncEnabled(bool enabled) async {
    final uid = _activeUid;
    if (uid == null || !_gateway.isAvailable) {
      _syncEnabled = false;
      _status = SyncStatus.off;
      _notify();
      return;
    }
    _syncEnabled = enabled;
    _status = enabled ? SyncStatus.idle : SyncStatus.off;
    if (!enabled) {
      _debounceTimer?.cancel();
      _dirtyPreferences = false;
      _dirtyLearning = false;
      _dirtyGamification = false;
    }
    _notify();

    if (_readProfile != null) {
      try {
        final profile = await _readProfile!(uid, enabled);
        await _gateway.writeProfile(
          profile,
          isCreate: !(_hasExistingCloudProfile?.call() ?? true),
        );
      } catch (_) {
        _status = SyncStatus.error;
        _notify();
      }
    }
  }

  void markPreferencesDirty() => _scheduleFlush(prefs: true);
  void markLearningDirty() => _scheduleFlush(learning: true);
  void markGamificationDirty() => _scheduleFlush(gamification: true);

  void _scheduleFlush({
    bool prefs = false,
    bool learning = false,
    bool gamification = false,
  }) {
    if (!_syncEnabled || _activeUid == null || !_gateway.isAvailable) return;
    if (prefs) _dirtyPreferences = true;
    if (learning) _dirtyLearning = true;
    if (gamification) _dirtyGamification = true;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () {
      flushPending();
    });
  }

  Future<bool> flushPending() async {
    _debounceTimer?.cancel();
    final uid = _activeUid;
    if (!_syncEnabled || uid == null || !_gateway.isAvailable) return false;
    if (!hasPendingChanges) return true;

    _status = SyncStatus.syncing;
    _notify();
    try {
      if (_dirtyPreferences && _readPreferences != null) {
        await _gateway.writePreferences(uid, await _readPreferences!());
        _dirtyPreferences = false;
      }
      if (_dirtyLearning && _readLearning != null) {
        await _gateway.writeLearning(uid, await _readLearning!());
        _dirtyLearning = false;
      }
      if (_dirtyGamification && _readGamification != null) {
        await _gateway.writeGamification(uid, await _readGamification!());
        _dirtyGamification = false;
      }
      _lastSyncedAt = DateTime.now().toUtc();
      _status = SyncStatus.idle;
      _notify();
      return true;
    } catch (_) {
      _status = SyncStatus.error;
      _notify();
      return false;
    }
  }

  Future<bool> syncNow() async {
    final uid = _activeUid;
    if (!_syncEnabled || uid == null || !_gateway.isAvailable) return false;
    _dirtyPreferences = true;
    _dirtyLearning = true;
    _dirtyGamification = true;
    return flushPending();
  }

  Future<void> detachAndClearCache() async {
    _debounceTimer?.cancel();
    _activeUid = null;
    _syncEnabled = false;
    _dirtyPreferences = false;
    _dirtyLearning = false;
    _dirtyGamification = false;
    _lastSyncedAt = null;
    _status = SyncStatus.off;
    await _gateway.clearLocalCache();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    super.dispose();
  }
}
