import 'dart:async';

import 'package:flutter/foundation.dart';

import 'notification_inbox_repository.dart';
import 'notification_models.dart';
import 'push_messaging_gateway.dart';

enum NotificationInboxStatus {
  initial,
  loading,
  ready,
  offline,
  error,
}

/// Manages CYBERELLE's privacy-first FCM notification preferences, language-
/// aware public topic subscriptions, deduplication, public inbox, and safe
/// deep-link queueing (always gated behind `AppSecurityGate`).
class NotificationController extends ChangeNotifier {
  NotificationController({
    PushMessagingGateway? messagingGateway,
    NotificationInboxGateway? inboxGateway,
    NotificationLocalStore? localStore,
    String initialScopePrefix = '',
  })  : _messaging = messagingGateway ?? const NoopPushMessagingGateway(),
        _inbox = inboxGateway ?? const NoopNotificationInboxGateway(),
        _store = localStore ?? NotificationLocalStore(),
        _scopePrefix = initialScopePrefix;

  static const int _maxDedupIds = 100;

  final PushMessagingGateway _messaging;
  final NotificationInboxGateway _inbox;
  final NotificationLocalStore _store;

  String _scopePrefix;
  bool _lastIsAr = true;
  bool _initialized = false;
  int _scopeEpoch = 0;
  bool _disposed = false;

  NotificationPreferences _preferences = const NotificationPreferences();
  NotificationPermissionStatus _permissionStatus =
      NotificationPermissionStatus.notDetermined;
  Set<String> _activeTopics = <String>{};
  final Set<String> _seenNotificationIds = <String>{};
  final List<String> _seenOrder = <String>[];

  // Inbox state
  NotificationInboxStatus _inboxStatus = NotificationInboxStatus.initial;
  List<PublicNotificationItem> _inboxItems = const [];
  Set<String> _readIds = <String>{};

  // Safe UI delivery queue (consumed by AppShell ONLY when unlocked)
  IncomingNotificationEvent? _foregroundBanner;
  ParsedNotificationRoute? _pendingRoute;

  StreamSubscription<IncomingNotificationEvent>? _fgSub;
  StreamSubscription<IncomingNotificationEvent>? _openSub;

  bool get isPushAvailable => _messaging.isAvailable;
  NotificationPreferences get preferences => _preferences;
  NotificationPermissionStatus get permissionStatus => _permissionStatus;
  Set<String> get activeTopics => Set.unmodifiable(_activeTopics);
  NotificationInboxStatus get inboxStatus => _inboxStatus;
  List<PublicNotificationItem> get inboxItems => _inboxItems;
  Set<String> get readIds => Set.unmodifiable(_readIds);
  int get unreadCount =>
      _inboxItems.where((item) => !_readIds.contains(item.id)).length;
  IncomingNotificationEvent? get foregroundBanner => _foregroundBanner;
  ParsedNotificationRoute? get pendingRoute => _pendingRoute;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Loads scope-isolated preferences and cached inbox WITHOUT prompting for
  /// OS notification permission at app launch.
  Future<void> init({
    required bool isAr,
    bool fetchRemote = true,
  }) async {
    _lastIsAr = isAr;
    _preferences = await _store.loadPreferences(_scopePrefix);
    _readIds = await _store.loadReadIds(_scopePrefix);
    _inboxItems = await _store.loadCachedInbox(_scopePrefix);
    if (_inboxItems.isNotEmpty) {
      _inboxStatus = NotificationInboxStatus.ready;
    }

    _permissionStatus = _messaging.isAvailable
        ? await _messaging.getPermissionStatus()
        : NotificationPermissionStatus.unavailable;

    if (!_initialized) {
      _initialized = true;
      _fgSub = _messaging.onForegroundMessage.listen(
        (event) => handleIncomingEvent(event),
      );
      _openSub = _messaging.onMessageOpenedApp.listen(
        (event) => handleIncomingEvent(event),
      );
    }

    await _reconcileTopics(isAr: isAr);

    if (_messaging.isAvailable) {
      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        handleIncomingEvent(initial);
      }
    }

    if (fetchRemote) {
      unawaited(refreshInbox());
    } else {
      _notify();
    }
  }

  /// Contextual permission request triggered strictly by an explicit user tap.
  Future<NotificationPermissionStatus> requestEnableWithContext({
    required bool isAr,
  }) async {
    _lastIsAr = isAr;
    if (!_messaging.isAvailable) {
      _permissionStatus = NotificationPermissionStatus.unavailable;
      _preferences = _preferences.copyWith(
        pushEnabled: false,
        permissionRequestedOnce: true,
      );
      await _store.savePreferences(_scopePrefix, _preferences);
      _notify();
      return _permissionStatus;
    }

    final status = await _messaging.requestPermission();
    _permissionStatus = status;
    final enable = status.isGranted;
    _preferences = _preferences.copyWith(
      pushEnabled: enable,
      permissionRequestedOnce: true,
    );
    await _store.savePreferences(_scopePrefix, _preferences);
    await _reconcileTopics(isAr: isAr);
    _notify();
    return status;
  }

  Future<void> setPushEnabled(bool enabled, {required bool isAr}) async {
    _lastIsAr = isAr;
    if (enabled && !_permissionStatus.isGranted) {
      await requestEnableWithContext(isAr: isAr);
      return;
    }
    _preferences = _preferences.copyWith(pushEnabled: enabled);
    await _store.savePreferences(_scopePrefix, _preferences);
    await _reconcileTopics(isAr: isAr);
    _notify();
  }

  Future<void> setCategoryEnabled(
    NotificationCategoryPref category,
    bool enabled, {
    required bool isAr,
  }) async {
    _lastIsAr = isAr;
    _preferences = switch (category) {
      NotificationCategoryPref.newPosts =>
        _preferences.copyWith(newPostsEnabled: enabled),
      NotificationCategoryPref.securityAlerts =>
        _preferences.copyWith(securityAlertsEnabled: enabled),
      NotificationCategoryPref.announcements =>
        _preferences.copyWith(announcementsEnabled: enabled),
    };
    await _store.savePreferences(_scopePrefix, _preferences);
    await _reconcileTopics(isAr: isAr);
    _notify();
  }

  /// Switches language-aware topic subscriptions immediately on AR <-> EN toggle.
  Future<void> syncLanguageTopics({required bool isAr}) async {
    if (_lastIsAr == isAr) return;
    _lastIsAr = isAr;
    await _reconcileTopics(isAr: isAr);
    _notify();
  }

  /// Isolates notification preferences, read IDs, cache, and topic subscriptions
  /// across guest/account sign-in, logout, and account switching.
  Future<void> reloadForAccountScope(
    String nextScopePrefix, {
    required bool isAr,
  }) async {
    _scopeEpoch++;
    // Unsubscribe previous scope's active topics so another user's prefs never leak.
    await _unsubscribeAll(NotificationPreferences.allKnownTopics);
    _activeTopics = <String>{};
    _foregroundBanner = null;
    _pendingRoute = null;

    _scopePrefix = nextScopePrefix;
    _lastIsAr = isAr;
    _preferences = await _store.loadPreferences(_scopePrefix);
    _readIds = await _store.loadReadIds(_scopePrefix);
    _inboxItems = await _store.loadCachedInbox(_scopePrefix);
    await _reconcileTopics(isAr: isAr);
    _notify();
  }

  Future<void> _unsubscribeAll(Iterable<String> topics) async {
    if (!_messaging.isAvailable) return;
    for (final topic in topics) {
      await _messaging.unsubscribeFromTopic(topic);
    }
  }

  Future<void> _reconcileTopics({required bool isAr}) async {
    final desired = _permissionStatus.isGranted && _preferences.pushEnabled
        ? _preferences.computeTopics(isAr: isAr)
        : <String>{};

    final toUnsubscribe = _activeTopics
        .union(NotificationPreferences.allKnownTopics.toSet())
        .difference(desired);
    final toSubscribe = desired.difference(_activeTopics);

    if (_messaging.isAvailable) {
      // Only actively unsubscribe stale topics to keep platform calls minimal.
      for (final topic in toUnsubscribe) {
        if (_activeTopics.contains(topic) || _preferences.permissionRequestedOnce) {
          await _messaging.unsubscribeFromTopic(topic);
        }
      }
      for (final topic in toSubscribe) {
        await _messaging.subscribeToTopic(topic);
      }
    }
    _activeTopics = Set<String>.from(desired);
  }

  /// Processes an incoming notification event with bounded duplicate protection.
  bool handleIncomingEvent(IncomingNotificationEvent event) {
    if (_seenNotificationIds.contains(event.notificationId)) {
      return false;
    }
    _seenNotificationIds.add(event.notificationId);
    _seenOrder.add(event.notificationId);
    if (_seenOrder.length > _maxDedupIds) {
      final evicted = _seenOrder.removeAt(0);
      _seenNotificationIds.remove(evicted);
    }

    if (event.fromTap) {
      _pendingRoute = event.parsedRoute;
    } else {
      _foregroundBanner = event;
    }
    _notify();
    return true;
  }

  ParsedNotificationRoute? consumePendingRoute() {
    final next = _pendingRoute;
    if (next == null) return null;
    _pendingRoute = null;
    _notify();
    return next;
  }

  void dismissForegroundBanner() {
    if (_foregroundBanner == null) return;
    _foregroundBanner = null;
    _notify();
  }

  void queueRouteFromBanner() {
    final banner = _foregroundBanner;
    if (banner == null) return;
    _foregroundBanner = null;
    _pendingRoute = banner.parsedRoute;
    _notify();
  }

  Future<void> refreshInbox() async {
    final epoch = _scopeEpoch;
    if (!_inbox.isAvailable) {
      _inboxStatus = _inboxItems.isNotEmpty
          ? NotificationInboxStatus.ready
          : NotificationInboxStatus.offline;
      _notify();
      return;
    }
    if (_inboxItems.isEmpty) {
      _inboxStatus = NotificationInboxStatus.loading;
      _notify();
    }
    try {
      final fetched = await _inbox.fetchPublicNotifications(limit: 30);
      if (epoch != _scopeEpoch || _disposed) return;
      _inboxItems = fetched;
      _inboxStatus = NotificationInboxStatus.ready;
      await _store.saveCachedInbox(_scopePrefix, fetched);
      _notify();
    } catch (_) {
      if (epoch != _scopeEpoch || _disposed) return;
      _inboxStatus = _inboxItems.isNotEmpty
          ? NotificationInboxStatus.offline
          : NotificationInboxStatus.error;
      _notify();
    }
  }

  Future<void> markAsRead(String notificationId) async {
    if (_readIds.contains(notificationId)) return;
    _readIds = {..._readIds, notificationId};
    await _store.saveReadIds(_scopePrefix, _readIds);
    _notify();
  }

  Future<void> markAllAsRead() async {
    if (_inboxItems.isEmpty) return;
    _readIds = {
      ..._readIds,
      ..._inboxItems.map((e) => e.id),
    };
    await _store.saveReadIds(_scopePrefix, _readIds);
    _notify();
  }

  @override
  void dispose() {
    _scopeEpoch++;
    _disposed = true;
    _fgSub?.cancel();
    _openSub?.cancel();
    super.dispose();
  }
}
