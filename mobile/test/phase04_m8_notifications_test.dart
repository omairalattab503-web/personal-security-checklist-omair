import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/theme_controller.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/content_repository.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/biometric/app_security_gate.dart';
import 'package:nexaryx_security/features/notifications/notification_controller.dart';
import 'package:nexaryx_security/features/notifications/notification_inbox_repository.dart';
import 'package:nexaryx_security/features/notifications/notification_models.dart';
import 'package:nexaryx_security/features/notifications/notification_scope.dart';
import 'package:nexaryx_security/features/notifications/notification_settings_screen.dart';
import 'package:nexaryx_security/features/notifications/push_messaging_gateway.dart';
import 'package:nexaryx_security/state/app_controller.dart';

class _FakePushGateway implements PushMessagingGateway {
  _FakePushGateway({
    this.status = NotificationPermissionStatus.notDetermined,
    this.requestResult = NotificationPermissionStatus.authorized,
  });

  NotificationPermissionStatus status;
  NotificationPermissionStatus requestResult;

  final List<String> subscribed = [];
  final List<String> unsubscribed = [];
  int requestPermissionCalls = 0;

  final _fgController = StreamController<IncomingNotificationEvent>.broadcast();
  final _openController = StreamController<IncomingNotificationEvent>.broadcast();
  final _tokenController = StreamController<String>.broadcast();

  @override
  bool get isAvailable => true;

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async => status;

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    requestPermissionCalls += 1;
    status = requestResult;
    return requestResult;
  }

  @override
  Future<void> subscribeToTopic(String topic) async {
    subscribed.add(topic);
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    unsubscribed.add(topic);
  }

  @override
  Future<IncomingNotificationEvent?> getInitialMessage() async => null;

  @override
  Stream<IncomingNotificationEvent> get onForegroundMessage =>
      _fgController.stream;

  @override
  Stream<IncomingNotificationEvent> get onMessageOpenedApp =>
      _openController.stream;

  @override
  Future<String?> getToken() async => 'fake-fcm-token';

  @override
  Stream<String> get onTokenRefresh => _tokenController.stream;

  Future<void> dispose() async {
    await _fgController.close();
    await _openController.close();
    await _tokenController.close();
  }
}

class _FakeInboxGateway implements NotificationInboxGateway {
  @override
  bool get isAvailable => true;

  @override
  Future<List<PublicNotificationItem>> fetchPublicNotifications({
    int limit = 30,
  }) async =>
      const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late final NexaryxBundle bundle;

  setUpAll(() {
    final raw = File(ContentRepository.bundleAsset).readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 04 M8 — Route Allowlist Security', () {
    test('accepts approved cyberelle:// destinations and fails closed on unsafe URIs', () {
      expect(
        parseCyberelleNotificationRoute('cyberelle://inbox'),
        const ParsedNotificationRoute(destination: NotificationDestination.inbox),
      );
      expect(
        parseCyberelleNotificationRoute('cyberelle://posts/post_123'),
        const ParsedNotificationRoute(
          destination: NotificationDestination.post,
          postId: 'post_123',
        ),
      );
      expect(
        parseCyberelleNotificationRoute('cyberelle://alerts/alert-9'),
        const ParsedNotificationRoute(
          destination: NotificationDestination.alert,
          postId: 'alert-9',
        ),
      );
      expect(
        parseCyberelleNotificationRoute('cyberelle://announcements/ann_2'),
        const ParsedNotificationRoute(
          destination: NotificationDestination.announcement,
          postId: 'ann_2',
        ),
      );

      for (final unsafe in [
        null,
        '',
        'https://evil.example/posts/p1',
        'http://cyberelle.org/posts/p1',
        'javascript:alert(1)',
        'cyberelle://posts/../secrets',
        'cyberelle://posts/p1/extra',
        'cyberelle://admin/users',
        'cyberelle://posts/<script>',
        'cyberelle://posts/a%20b',
      ]) {
        expect(
          parseCyberelleNotificationRoute(unsafe),
          const ParsedNotificationRoute(
            destination: NotificationDestination.inbox,
          ),
          reason: 'Expected fail-closed inbox for: $unsafe',
        );
      }
    });
  });

  group('Phase 04 M8 — Language Topics, Dedup, Permission & Scope Isolation', () {
    test('does not request permission on startup, updates topics on language switch & category toggle', () async {
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.notDetermined,
        requestResult: NotificationPermissionStatus.authorized,
      );
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: _FakeInboxGateway(),
      );

      await nc.init(isAr: true, fetchRemote: false);
      expect(gw.requestPermissionCalls, 0);
      expect(nc.activeTopics, isEmpty);

      // Explicit contextual opt-in subscribes ONLY to Arabic public topics
      final status = await nc.requestEnableWithContext(isAr: true);
      expect(status, NotificationPermissionStatus.authorized);
      expect(
        nc.activeTopics,
        {'posts_ar', 'security_alerts_ar', 'announcements_ar'},
      );
      expect(
        nc.activeTopics.every((t) => !t.contains('gender') && !t.contains('female') && !t.contains('male')),
        isTrue,
      );

      // Disable announcements -> unsubscribes announcements_ar
      await nc.setCategoryEnabled(
        NotificationCategoryPref.announcements,
        false,
        isAr: true,
      );
      expect(nc.activeTopics, {'posts_ar', 'security_alerts_ar'});
      expect(gw.unsubscribed, contains('announcements_ar'));

      // Switch language AR -> EN -> unsubscribes AR, subscribes EN
      await nc.syncLanguageTopics(isAr: false);
      expect(nc.activeTopics, {'posts_en', 'security_alerts_en'});
      expect(gw.unsubscribed, containsAll(['posts_ar', 'security_alerts_ar']));
      expect(gw.subscribed, containsAll(['posts_en', 'security_alerts_en']));

      nc.dispose();
      await gw.dispose();
    });

    test('deduplicates repeated notification events and stays functional when permission denied', () async {
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.notDetermined,
        requestResult: NotificationPermissionStatus.denied,
      );
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: _FakeInboxGateway(),
      );

      await nc.init(isAr: true, fetchRemote: false);
      final denied = await nc.requestEnableWithContext(isAr: true);
      expect(denied, NotificationPermissionStatus.denied);
      expect(nc.preferences.pushEnabled, isFalse);
      expect(nc.activeTopics, isEmpty);

      final evt = IncomingNotificationEvent(
        notificationId: 'dup-1',
        type: 'security_alert',
        title: 'Security Alert',
        body: 'Test',
        route: 'cyberelle://alerts/p1',
        receivedAt: DateTime.utc(2027, 1, 2),
      );
      expect(nc.handleIncomingEvent(evt), isTrue);
      expect(nc.handleIncomingEvent(evt), isFalse);
      expect(nc.foregroundBanner?.notificationId, 'dup-1');

      nc.dispose();
      await gw.dispose();
    });

    test('isolates notification preferences and topics across account switches & logout', () async {
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.authorized,
        requestResult: NotificationPermissionStatus.authorized,
      );
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: _FakeInboxGateway(),
        initialScopePrefix: 'acct_a_',
      );

      await nc.init(isAr: true, fetchRemote: false);
      await nc.setPushEnabled(true, isAr: true);
      expect(nc.activeTopics, {'posts_ar', 'security_alerts_ar', 'announcements_ar'});

      // Switch to Account B -> unsubscribes previous topics and starts isolated
      await nc.reloadForAccountScope('acct_b_', isAr: false);
      expect(nc.preferences.pushEnabled, isFalse);
      expect(nc.activeTopics, isEmpty);
      expect(gw.unsubscribed, contains('posts_ar'));

      // Switch back to Account A -> restores Account A preferences cleanly
      await nc.reloadForAccountScope('acct_a_', isAr: true);
      expect(nc.preferences.pushEnabled, isTrue);
      expect(nc.activeTopics, {'posts_ar', 'security_alerts_ar', 'announcements_ar'});

      nc.dispose();
      await gw.dispose();
    });
  });

  group('Phase 04 M8 — Tier 1 Static Isolation & MaterialApp Rebuild Isolation', () {
    test('zero firebase_messaging imports exist inside Tier 1 sensitive modules', () {
      for (final rel in [
        'lib/features/basirah',
        'lib/features/protection',
        'lib/core/security',
      ]) {
        final dir = Directory(rel);
        if (!dir.existsSync()) continue;
        for (final entity in dir.listSync(recursive: true)) {
          if (entity is File && entity.path.endsWith('.dart')) {
            final content = entity.readAsStringSync();
            expect(
              content.contains('firebase_messaging'),
              isFalse,
              reason: 'Forbidden firebase_messaging import in ${entity.path}',
            );
          }
        }
      }
    });

    testWidgets('notification state mutations cause zero MaterialApp rebuilds', (tester) async {
      final themeCtrl = ThemeController(
        initialThemeId: CyberelleThemeId.instaDark,
        initialIsAr: true,
      );
      final appCtrl = AppController(
        bundle: bundle,
        repository: ProgressRepository(),
        initialState: const ProgressSnapshot(
          completed: {},
          ignored: {},
          bookmarks: {},
          viewedItems: {},
          recentItemIds: [],
          language: 'ar',
          themeMode: 'dark',
        ),
        themeController: themeCtrl,
      );
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.authorized,
      );
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: _FakeInboxGateway(),
      );
      addTearDown(gw.dispose);
      addTearDown(nc.dispose);
      await nc.init(isAr: true, fetchRemote: false);

      var builds = 0;
      await tester.pumpWidget(
        NexaryxApp(
          controller: appCtrl,
          themeController: themeCtrl,
          notificationController: nc,
          animateAmbient: false,
          skipIntro: true,
          onMaterialAppBuild: () => builds += 1,
        ),
      );
      await tester.pump();
      final baseline = builds;

      nc.handleIncomingEvent(
        IncomingNotificationEvent(
          notificationId: 'fg-1',
          type: 'security_alert',
          title: 'Alert',
          body: 'Stay safe',
          route: 'cyberelle://alerts/p1',
          receivedAt: DateTime.utc(2027, 1, 2),
        ),
      );
      await tester.pump();
      expect(builds, baseline);
      expect(find.text('Alert'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('keeps notification deep link queued while Cyber Guardian lock is active', (tester) async {
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.authorized,
      );
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: _FakeInboxGateway(),
      );
      addTearDown(gw.dispose);
      addTearDown(nc.dispose);
      await nc.init(isAr: false, fetchRemote: false);

      nc.handleIncomingEvent(
        IncomingNotificationEvent(
          notificationId: 'locked-tap',
          type: 'security_alert',
          title: 'Locked Alert',
          body: 'Should wait for unlock',
          route: 'cyberelle://alerts/p1',
          receivedAt: DateTime.utc(2027, 1, 2),
          fromTap: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: NotificationScope(
            controller: nc,
            child: AppSecurityGateScope(
              active: true,
              isLocked: true,
              child: Builder(
                builder: (context) {
                  final locked =
                      AppSecurityGateScope.maybeOf(context)?.isLocked ?? false;
                  return Scaffold(
                    body: Text(
                      locked ? 'LOCKED_STATE' : 'UNLOCKED_STATE',
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      expect(find.text('LOCKED_STATE'), findsOneWidget);
      // Pending route MUST remain unconsumed while locked
      expect(nc.pendingRoute?.postId, 'p1');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('NotificationSettingsScreen renders denied hint without crashing', (tester) async {
      final themeCtrl = ThemeController(
        initialThemeId: CyberelleThemeId.instaDark,
        initialIsAr: false,
      );
      final appCtrl = AppController(
        bundle: bundle,
        repository: ProgressRepository(),
        initialState: const ProgressSnapshot(
          completed: {},
          ignored: {},
          bookmarks: {},
          viewedItems: {},
          recentItemIds: [],
          language: 'ar',
          themeMode: 'dark',
        ),
        themeController: themeCtrl,
      );
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.denied,
      );
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: _FakeInboxGateway(),
      );
      addTearDown(gw.dispose);
      addTearDown(nc.dispose);
      await nc.init(isAr: false, fetchRemote: false);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeCtrl.activeThemeData,
          home: NotificationSettingsScreen(
            appController: appCtrl,
            notificationController: nc,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Permission Denied'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('Phase 04 M9 — Async Epoch Guard & Tier 1 Publishing Isolation', () {
    test('discards stale refreshInbox responses after reloadForAccountScope', () async {
      final gw = _FakePushGateway(
        status: NotificationPermissionStatus.authorized,
      );
      final staleInbox = _CompleterInboxGateway();
      final nc = NotificationController(
        messagingGateway: gw,
        inboxGateway: staleInbox,
        initialScopePrefix: 'acct_a_',
      );
      addTearDown(gw.dispose);
      addTearDown(nc.dispose);
      await nc.init(isAr: true, fetchRemote: false);

      final inflight = nc.refreshInbox();
      await nc.reloadForAccountScope('acct_b_', isAr: false);
      staleInbox.completer.complete([
        PublicNotificationItem(
          id: 'stale-acct-a',
          type: 'announcement',
          titleAr: 'قديم',
          titleEn: 'Stale',
          bodyAr: 'يجب تجاهله',
          bodyEn: 'Must be discarded',
          route: 'cyberelle://inbox',
          publishedAt: DateTime.utc(2027, 1, 2),
        ),
      ]);
      await inflight;

      expect(nc.inboxItems, isEmpty);
    });
  });
}

class _CompleterInboxGateway implements NotificationInboxGateway {
  final Completer<List<PublicNotificationItem>> completer =
      Completer<List<PublicNotificationItem>>();

  @override
  bool get isAvailable => true;

  @override
  Future<List<PublicNotificationItem>> fetchPublicNotifications({
    int limit = 30,
  }) =>
      completer.future;
}
