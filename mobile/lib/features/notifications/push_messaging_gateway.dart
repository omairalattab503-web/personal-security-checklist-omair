import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../publishing/publishing_models.dart';
import 'notification_models.dart';

/// Top-level background FCM handler. Lightweight and PII-free — never logs
/// message contents or credentials and never touches UI state.
@pragma('vm:entry-point')
Future<void> cyberelleBackgroundMessageHandler(RemoteMessage message) async {
  // Handled silently by OS notification tray; tap opens app via
  // `getInitialMessage()` or `onMessageOpenedApp` where route validation runs.
}

/// Abstract push messaging boundary keeping Firebase Messaging isolated and
/// fully mockable in unit/widget tests and offline Guest Mode.
abstract class PushMessagingGateway {
  bool get isAvailable;

  Future<NotificationPermissionStatus> getPermissionStatus();

  Future<NotificationPermissionStatus> requestPermission();

  Future<void> subscribeToTopic(String topic);

  Future<void> unsubscribeFromTopic(String topic);

  Future<IncomingNotificationEvent?> getInitialMessage();

  Stream<IncomingNotificationEvent> get onForegroundMessage;

  Stream<IncomingNotificationEvent> get onMessageOpenedApp;

  Future<String?> getToken();

  Stream<String> get onTokenRefresh;
}

NotificationPermissionStatus _mapAuthStatus(AuthorizationStatus status) {
  return switch (status) {
    AuthorizationStatus.authorized => NotificationPermissionStatus.authorized,
    AuthorizationStatus.provisional => NotificationPermissionStatus.provisional,
    AuthorizationStatus.denied ||
    AuthorizationStatus.deniedPermanently =>
      NotificationPermissionStatus.denied,
    AuthorizationStatus.notDetermined =>
      NotificationPermissionStatus.notDetermined,
  };
}

IncomingNotificationEvent? _mapRemoteMessage(
  RemoteMessage msg, {
  required bool fromTap,
}) {
  final data = msg.data;
  final rawId = sanitizeRemoteText(
    data['notificationId'] ?? msg.messageId ?? '',
    maxLength: 128,
  );
  final id = rawId.isNotEmpty
      ? rawId
      : 'msg-${DateTime.now().millisecondsSinceEpoch}';
  final title = sanitizeRemoteText(
    msg.notification?.title ?? data['title'] ?? '',
    maxLength: 160,
  );
  final body = sanitizeRemoteText(
    msg.notification?.body ?? data['body'] ?? '',
    maxLength: 320,
  );
  final type = sanitizeRemoteText(data['type'] ?? 'announcement', maxLength: 40);
  final rawRoute = sanitizeRemoteText(data['route'] ?? '', maxLength: 240);
  final rawPostId = sanitizeRemoteText(data['postId'] ?? '', maxLength: 128);
  final fallbackRoute = rawPostId.isNotEmpty
      ? (type == 'security_alert'
          ? 'cyberelle://alerts/$rawPostId'
          : 'cyberelle://posts/$rawPostId')
      : 'cyberelle://inbox';
  final parsedRoute =
      parseCyberelleNotificationRoute(rawRoute.isNotEmpty ? rawRoute : fallbackRoute);

  return IncomingNotificationEvent(
    notificationId: id,
    type: type.isEmpty ? 'announcement' : type,
    title: title,
    body: body,
    route: parsedRoute.canonicalRoute,
    postId: parsedRoute.postId,
    receivedAt: (msg.sentTime ?? DateTime.now()).toUtc(),
    fromTap: fromTap,
  );
}

/// Live Firebase Cloud Messaging gateway. Never prompts for permissions on init.
class FirebasePushMessagingGateway implements PushMessagingGateway {
  FirebasePushMessagingGateway({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  bool get isAvailable => true;

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async {
    try {
      final settings = await _messaging.getNotificationSettings();
      return _mapAuthStatus(settings.authorizationStatus);
    } catch (e) {
      debugPrint('FCM getNotificationSettings unavailable: ${e.runtimeType}');
      return NotificationPermissionStatus.unavailable;
    }
  }

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      return _mapAuthStatus(settings.authorizationStatus);
    } catch (e) {
      debugPrint('FCM requestPermission unavailable: ${e.runtimeType}');
      return NotificationPermissionStatus.unavailable;
    }
  }

  @override
  Future<void> subscribeToTopic(String topic) async {
    if (!NotificationPreferences.allKnownTopics.contains(topic)) return;
    try {
      await _messaging.subscribeToTopic(topic);
    } catch (e) {
      debugPrint('FCM subscribeToTopic error ($topic): ${e.runtimeType}');
    }
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    if (!NotificationPreferences.allKnownTopics.contains(topic)) return;
    try {
      await _messaging.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('FCM unsubscribeFromTopic error ($topic): ${e.runtimeType}');
    }
  }

  @override
  Future<IncomingNotificationEvent?> getInitialMessage() async {
    try {
      final msg = await _messaging.getInitialMessage();
      if (msg == null) return null;
      return _mapRemoteMessage(msg, fromTap: true);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<IncomingNotificationEvent> get onForegroundMessage =>
      FirebaseMessaging.onMessage
          .map((m) => _mapRemoteMessage(m, fromTap: false))
          .where((e) => e != null)
          .cast<IncomingNotificationEvent>();

  @override
  Stream<IncomingNotificationEvent> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp
          .map((m) => _mapRemoteMessage(m, fromTap: true))
          .where((e) => e != null)
          .cast<IncomingNotificationEvent>();

  @override
  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;
}

/// Safe offline / unconfigured fallback gateway.
class NoopPushMessagingGateway implements PushMessagingGateway {
  const NoopPushMessagingGateway();

  @override
  bool get isAvailable => false;

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async =>
      NotificationPermissionStatus.unavailable;

  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      NotificationPermissionStatus.unavailable;

  @override
  Future<void> subscribeToTopic(String topic) async {}

  @override
  Future<void> unsubscribeFromTopic(String topic) async {}

  @override
  Future<IncomingNotificationEvent?> getInitialMessage() async => null;

  @override
  Stream<IncomingNotificationEvent> get onForegroundMessage =>
      const Stream.empty();

  @override
  Stream<IncomingNotificationEvent> get onMessageOpenedApp =>
      const Stream.empty();

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}
