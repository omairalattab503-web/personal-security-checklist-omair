import 'dart:convert';

import '../publishing/publishing_models.dart';

/// OS-level push notification permission status.
enum NotificationPermissionStatus {
  notDetermined,
  authorized,
  provisional,
  denied,
  unavailable;

  bool get isGranted => this == authorized || this == provisional;
}

/// Public notification categories exposed in CYBERELLE preferences.
/// Strictly zero gender-based or private-account categories.
enum NotificationCategoryPref {
  newPosts,
  securityAlerts,
  announcements,
}

/// Persisted per-scope notification preferences (Tier 2, device-local).
class NotificationPreferences {
  const NotificationPreferences({
    this.pushEnabled = false,
    this.newPostsEnabled = true,
    this.securityAlertsEnabled = true,
    this.announcementsEnabled = true,
    this.permissionRequestedOnce = false,
  });

  final bool pushEnabled;
  final bool newPostsEnabled;
  final bool securityAlertsEnabled;
  final bool announcementsEnabled;
  final bool permissionRequestedOnce;

  /// Canonical public FCM topics matching backend `resolveTopicsForNotification`.
  static const List<String> allKnownTopics = [
    'posts_ar',
    'posts_en',
    'security_alerts_ar',
    'security_alerts_en',
    'announcements_ar',
    'announcements_en',
  ];

  NotificationPreferences copyWith({
    bool? pushEnabled,
    bool? newPostsEnabled,
    bool? securityAlertsEnabled,
    bool? announcementsEnabled,
    bool? permissionRequestedOnce,
  }) {
    return NotificationPreferences(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      newPostsEnabled: newPostsEnabled ?? this.newPostsEnabled,
      securityAlertsEnabled:
          securityAlertsEnabled ?? this.securityAlertsEnabled,
      announcementsEnabled: announcementsEnabled ?? this.announcementsEnabled,
      permissionRequestedOnce:
          permissionRequestedOnce ?? this.permissionRequestedOnce,
    );
  }

  /// Active language-aware public topics for the current user preferences.
  Set<String> computeTopics({required bool isAr}) {
    if (!pushEnabled) return const {};
    final suffix = isAr ? 'ar' : 'en';
    final topics = <String>{};
    if (newPostsEnabled) topics.add('posts_$suffix');
    if (securityAlertsEnabled) topics.add('security_alerts_$suffix');
    if (announcementsEnabled) topics.add('announcements_$suffix');
    return topics;
  }

  Map<String, dynamic> toJson() => {
        'pushEnabled': pushEnabled,
        'newPostsEnabled': newPostsEnabled,
        'securityAlertsEnabled': securityAlertsEnabled,
        'announcementsEnabled': announcementsEnabled,
        'permissionRequestedOnce': permissionRequestedOnce,
      };

  static NotificationPreferences fromJson(Map<String, dynamic>? json) {
    if (json == null) return const NotificationPreferences();
    return NotificationPreferences(
      pushEnabled: json['pushEnabled'] == true,
      newPostsEnabled: json['newPostsEnabled'] != false,
      securityAlertsEnabled: json['securityAlertsEnabled'] != false,
      announcementsEnabled: json['announcementsEnabled'] != false,
      permissionRequestedOnce: json['permissionRequestedOnce'] == true,
    );
  }

  String encode() => jsonEncode(toJson());

  static NotificationPreferences decode(String? raw) {
    if (raw == null || raw.isEmpty) return const NotificationPreferences();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return fromJson(decoded);
    } catch (_) {
      // Corrupt preference payload falls back safely.
    }
    return const NotificationPreferences();
  }
}

/// Safe internal deep-link destinations allowed from notifications.
enum NotificationDestination {
  inbox,
  post,
  alert,
  announcement,
}

final RegExp _safePostIdRe = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

class ParsedNotificationRoute {
  const ParsedNotificationRoute({
    required this.destination,
    this.postId,
  });

  final NotificationDestination destination;
  final String? postId;

  String get canonicalRoute => switch (destination) {
        NotificationDestination.post when postId != null =>
          'cyberelle://posts/$postId',
        NotificationDestination.alert when postId != null =>
          'cyberelle://alerts/$postId',
        NotificationDestination.announcement when postId != null =>
          'cyberelle://announcements/$postId',
        _ => 'cyberelle://inbox',
      };

  @override
  bool operator ==(Object other) =>
      other is ParsedNotificationRoute &&
      other.destination == destination &&
      other.postId == postId;

  @override
  int get hashCode => Object.hash(destination, postId);
}

/// Strict allowlist parser for notification deep links.
///
/// Accepts ONLY:
/// - `cyberelle://inbox`
/// - `cyberelle://posts/<safeId>`
/// - `cyberelle://alerts/<safeId>`
/// - `cyberelle://announcements/<safeId>`
///
/// Rejects `http://`, `https://`, `javascript:`, path traversal, unknown hosts,
/// query injections, and malformed identifiers by failing closed to `inbox`.
ParsedNotificationRoute parseCyberelleNotificationRoute(String? raw) {
  if (raw == null) {
    return const ParsedNotificationRoute(
      destination: NotificationDestination.inbox,
    );
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.contains('..') || trimmed.contains('\\')) {
    return const ParsedNotificationRoute(
      destination: NotificationDestination.inbox,
    );
  }

  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.scheme.toLowerCase() != 'cyberelle') {
    return const ParsedNotificationRoute(
      destination: NotificationDestination.inbox,
    );
  }

  final host = uri.host.toLowerCase();
  if (host == 'inbox' && uri.pathSegments.isEmpty) {
    return const ParsedNotificationRoute(
      destination: NotificationDestination.inbox,
    );
  }

  if (uri.pathSegments.length != 1) {
    return const ParsedNotificationRoute(
      destination: NotificationDestination.inbox,
    );
  }

  final candidateId = uri.pathSegments.first.trim();
  if (!_safePostIdRe.hasMatch(candidateId)) {
    return const ParsedNotificationRoute(
      destination: NotificationDestination.inbox,
    );
  }

  return switch (host) {
    'posts' => ParsedNotificationRoute(
        destination: NotificationDestination.post,
        postId: candidateId,
      ),
    'alerts' => ParsedNotificationRoute(
        destination: NotificationDestination.alert,
        postId: candidateId,
      ),
    'announcements' => ParsedNotificationRoute(
        destination: NotificationDestination.announcement,
        postId: candidateId,
      ),
    _ => const ParsedNotificationRoute(
        destination: NotificationDestination.inbox,
      ),
  };
}

/// Incoming FCM event normalized across foreground, background tap & cold start.
class IncomingNotificationEvent {
  const IncomingNotificationEvent({
    required this.notificationId,
    required this.type,
    required this.title,
    required this.body,
    required this.route,
    required this.receivedAt,
    this.postId,
    this.fromTap = false,
  });

  final String notificationId;
  final String type;
  final String title;
  final String body;
  final String route;
  final String? postId;
  final DateTime receivedAt;
  final bool fromTap;

  ParsedNotificationRoute get parsedRoute =>
      parseCyberelleNotificationRoute(route);
}

/// Public non-PII notification document mirrored from `/public_notifications/{id}`.
class PublicNotificationItem {
  const PublicNotificationItem({
    required this.id,
    required this.type,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    required this.route,
    required this.publishedAt,
    this.targetPostId,
  });

  final String id;
  final String type;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String route;
  final String? targetPostId;
  final DateTime publishedAt;

  String title(bool isAr) => isAr
      ? (titleAr.isNotEmpty ? titleAr : titleEn)
      : (titleEn.isNotEmpty ? titleEn : titleAr);

  String body(bool isAr) => isAr
      ? (bodyAr.isNotEmpty ? bodyAr : bodyEn)
      : (bodyEn.isNotEmpty ? bodyEn : bodyAr);

  ParsedNotificationRoute get parsedRoute =>
      parseCyberelleNotificationRoute(route);

  static PublicNotificationItem? tryFromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    final cleanId = sanitizeRemoteText(id, maxLength: 128);
    if (cleanId.isEmpty) return null;
    if (map['published'] != true) return null;

    final titleAr = sanitizeRemoteText(map['titleAr'], maxLength: 160);
    final titleEn = sanitizeRemoteText(map['titleEn'], maxLength: 160);
    if (titleAr.isEmpty && titleEn.isEmpty) return null;

    final rawPostId = sanitizeRemoteText(map['targetPostId'], maxLength: 128);
    final safePostId = _safePostIdRe.hasMatch(rawPostId) ? rawPostId : null;
    final rawRoute = sanitizeRemoteText(map['route'], maxLength: 240);
    final parsedRoute = parseCyberelleNotificationRoute(rawRoute);

    return PublicNotificationItem(
      id: cleanId,
      type: sanitizeRemoteText(map['type'], maxLength: 40),
      titleAr: titleAr,
      titleEn: titleEn,
      bodyAr: sanitizeRemoteText(map['bodyAr'], maxLength: 320),
      bodyEn: sanitizeRemoteText(map['bodyEn'], maxLength: 320),
      route: parsedRoute.canonicalRoute,
      targetPostId: safePostId ?? parsedRoute.postId,
      publishedAt: parseFirestoreDate(map['publishedAt']) ??
          parseFirestoreDate(map['createdAt']) ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toCacheJson() => {
        'id': id,
        'published': true,
        'type': type,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'bodyAr': bodyAr,
        'bodyEn': bodyEn,
        'route': route,
        'targetPostId': targetPostId,
        'publishedAt': publishedAt.toUtc().toIso8601String(),
      };
}
