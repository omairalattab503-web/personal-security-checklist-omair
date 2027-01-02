import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/theme_controller.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/content_repository.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/notifications/notification_controller.dart';
import 'package:nexaryx_security/features/notifications/notification_inbox_repository.dart';
import 'package:nexaryx_security/features/notifications/notification_inbox_screen.dart';
import 'package:nexaryx_security/features/notifications/notification_models.dart';
import 'package:nexaryx_security/features/notifications/notification_settings_screen.dart';
import 'package:nexaryx_security/features/notifications/push_messaging_gateway.dart';
import 'package:nexaryx_security/features/publishing/dynamic_posts_controller.dart';
import 'package:nexaryx_security/features/publishing/post_detail_screen.dart';
import 'package:nexaryx_security/features/publishing/publishing_models.dart';
import 'package:nexaryx_security/state/app_controller.dart';

const bool _captureEnabled =
    bool.fromEnvironment('CAPTURE_PHASE04_M8_SCREENSHOTS', defaultValue: false);

const String _outDir = 'build/phase04-m8-screenshots';

class _ShotPushGateway implements PushMessagingGateway {
  _ShotPushGateway(this._status);
  final NotificationPermissionStatus _status;

  @override
  bool get isAvailable => true;
  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async => _status;
  @override
  Future<NotificationPermissionStatus> requestPermission() async => _status;
  @override
  Future<void> subscribeToTopic(String topic) async {}
  @override
  Future<void> unsubscribeFromTopic(String topic) async {}
  @override
  Future<IncomingNotificationEvent?> getInitialMessage() async => null;
  @override
  Stream<IncomingNotificationEvent> get onForegroundMessage => const Stream.empty();
  @override
  Stream<IncomingNotificationEvent> get onMessageOpenedApp => const Stream.empty();
  @override
  Future<String?> getToken() async => null;
  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

class _ShotInboxGateway implements NotificationInboxGateway {
  _ShotInboxGateway(this.items);
  final List<PublicNotificationItem> items;

  @override
  bool get isAvailable => true;
  @override
  Future<List<PublicNotificationItem>> fetchPublicNotifications({
    int limit = 30,
  }) async =>
      items;
}

Future<void> _loadMaterialIcons() async {
  final candidates = <String>[];
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    candidates.add(
      '$envRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  }
  try {
    final exe = File(Platform.resolvedExecutable);
    final flutterRoot = exe.parent.parent.parent.parent.parent.path;
    candidates.add(
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  } catch (_) {}
  for (final path in candidates) {
    final f = File(path);
    if (f.existsSync()) {
      final bytes = await f.readAsBytes();
      final loader = FontLoader('MaterialIcons');
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      return;
    }
  }
}

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final path in files) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await loader.load();
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String filename,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 260));
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
  final byteData = await tester.runAsync(
    () => image!.toByteData(format: ui.ImageByteFormat.png),
  );
  final bytes = byteData!.buffer.asUint8List();
  await tester.runAsync(() async {
    final file = File('$_outDir/$filename');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  });
  image?.dispose();
}

void main() {
  if (!_captureEnabled) {
    test('Phase 04 M8 screenshots skipped unless CAPTURE_PHASE04_M8_SCREENSHOTS=true', () {
      expect(true, isTrue);
    });
    return;
  }

  late NexaryxBundle bundle;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    bundle = NexaryxBundle.fromJson(
      jsonDecode(File(ContentRepository.bundleAsset).readAsStringSync())
          as Map<String, dynamic>,
    );

    await _loadFont('Alexandria', [
      'assets/fonts/Alexandria-Medium.ttf',
      'assets/fonts/Alexandria-SemiBold.ttf',
      'assets/fonts/Alexandria-Bold.ttf',
      'assets/fonts/Alexandria-ExtraBold.ttf',
    ]);
    await _loadFont('ReadexPro', [
      'assets/fonts/ReadexPro-Regular.ttf',
      'assets/fonts/ReadexPro-Medium.ttf',
      'assets/fonts/ReadexPro-SemiBold.ttf',
      'assets/fonts/ReadexPro-Bold.ttf',
    ]);
    await _loadFont('Cairo', [
      'assets/fonts/Cairo-Regular.ttf',
      'assets/fonts/Cairo-SemiBold.ttf',
      'assets/fonts/Cairo-Bold.ttf',
      'assets/fonts/Cairo-ExtraBold.ttf',
    ]);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
      'assets/fonts/Tajawal-ExtraBold.ttf',
    ]);
    await _loadFont('Inter', [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
      'assets/fonts/Inter-ExtraBold.ttf',
    ]);
    await _loadFont('JetBrainsMono', [
      'assets/fonts/JetBrainsMono-Variable.ttf',
    ]);
    await _loadMaterialIcons();
  });

  final sampleInbox = <PublicNotificationItem>[
    PublicNotificationItem(
      id: 'pub-alert-1',
      type: 'security_alert',
      titleAr: 'تنبيه أمني عاجل: روابط تصيّد عبر واتساب',
      titleEn: 'Urgent Security Alert: WhatsApp Phishing Links',
      bodyAr: 'تجنّبي فتح روابط تفعيل الحساب أو مشاركة رمز التحقق مع أي شخص.',
      bodyEn: 'Never open account-verification links or share OTP codes.',
      route: 'cyberelle://alerts/post-alert-1',
      targetPostId: 'post-alert-1',
      publishedAt: DateTime.utc(2027, 1, 2, 14, 20),
    ),
    PublicNotificationItem(
      id: 'pub-post-2',
      type: 'new_post',
      titleAr: 'دليل جديد: حماية حساباتك بالمصادقة الثنائية',
      titleEn: 'New Guide: Secure Accounts With 2FA',
      bodyAr: 'خطوات عملية سريعة لتفعيل المصادقة الثنائية على أهم تطبيقاتك.',
      bodyEn: 'Quick practical steps to enable 2FA across your essential apps.',
      route: 'cyberelle://posts/post-2fa-2',
      targetPostId: 'post-2fa-2',
      publishedAt: DateTime.utc(2027, 1, 1, 18, 0),
    ),
    PublicNotificationItem(
      id: 'pub-ann-3',
      type: 'announcement',
      titleAr: 'تحديث منصة CYBERELLE: مكتبة التوعية المتجددة',
      titleEn: 'CYBERELLE Update: Refreshed Awareness Library',
      bodyAr: 'أصبح بإمكانك متابعة التنبيهات العامة بأمان دون أي تتبع.',
      bodyEn: 'Follow public security advisories safely with zero tracking.',
      route: 'cyberelle://inbox',
      publishedAt: DateTime.utc(2026, 12, 30, 10, 0),
    ),
  ];

  final samplePost = PublishedPost(
    id: 'post-alert-1',
    slug: 'whatsapp-otp-takeover-alert',
    contentType: PublishedContentType.securityAlert,
    alertSeverity: PublishedAlertSeverity.critical,
    titleAr: 'تنبيه أمني عاجل: حماية حساب واتساب من الاختراق',
    titleEn: 'Urgent Security Alert: Protect WhatsApp Accounts',
    summaryAr: 'تعرفي على أسلوب انتحال الدعم الفني وكيف تحمين رمز التحقق بخطوتين.',
    summaryEn: 'Learn how impersonation scams target OTP codes and how to stay protected.',
    blocksAr: const [
      PostContentBlock(
        type: PostBlockType.calloutWarning,
        title: 'لا تشاركي رمز التحقق أبداً',
        text: 'أي رسالة تطلب منك رمز المكوّن من 6 أرقام هي محاولة اختراق فورية.',
      ),
      PostContentBlock(
        type: PostBlockType.heading,
        level: 2,
        text: 'خطوات الحماية السريعة',
      ),
      PostContentBlock(
        type: PostBlockType.bulletList,
        items: [
          'فعّلي التحقق بخطوتين مع رمز PIN خاص بك.',
          'أضيفي بريداً إلكترونياً للاسترداد.',
          'تجاهلي الرسائل العاجلة من أرقام غير معروفة.',
        ],
      ),
    ],
    blocksEn: const [
      PostContentBlock(
        type: PostBlockType.calloutWarning,
        title: 'Never Share Your Verification Code',
        text: 'Any message asking for your 6-digit code is an account takeover attempt.',
      ),
    ],
    categoryId: 'security-alerts',
    tagIds: const ['two-factor', 'phishing'],
    authorDisplayName: 'م. عمير العطاب',
    featured: true,
    readingTimeMin: 3,
    publishedAt: DateTime.utc(2027, 1, 2, 14, 20),
  );

  testWidgets('capture 8 Phase 04 M8 mobile screenshots', (tester) async {
    Future<void> shoot({
      required String file,
      required CyberelleThemeId themeId,
      required bool isAr,
      required NotificationPermissionStatus perm,
      required bool pushEnabled,
      required Widget Function(AppController, NotificationController) builder,
    }) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final tc = ThemeController(initialThemeId: themeId, initialIsAr: isAr);
      final app = AppController(
        bundle: bundle,
        repository: ProgressRepository(),
        initialState: ProgressSnapshot(
          completed: const {},
          ignored: const {},
          bookmarks: const {},
          viewedItems: const {},
          recentItemIds: const [],
          language: isAr ? 'ar' : 'en',
          themeMode: 'dark',
        ),
        themeController: tc,
      );
      final nc = NotificationController(
        messagingGateway: _ShotPushGateway(perm),
        inboxGateway: _ShotInboxGateway(sampleInbox),
      );
      await nc.init(isAr: isAr, fetchRemote: true);
      if (pushEnabled && perm.isGranted) {
        await nc.setPushEnabled(true, isAr: isAr);
      }
      await nc.markAsRead(sampleInbox.last.id);

      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: tc.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: tc.activeThemeData,
            home: builder(app, nc),
          ),
        ),
      );
      await _capture(tester, key, file);
      await tester.pumpWidget(const SizedBox.shrink());
      nc.dispose();
    }

    await shoot(
      file: '01_notif_settings_ar_light.png',
      themeId: CyberelleThemeId.instaLight,
      isAr: true,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, n) => NotificationSettingsScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '02_notif_settings_ar_dark.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, n) => NotificationSettingsScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '03_notif_settings_en.png',
      themeId: CyberelleThemeId.instaLight,
      isAr: false,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, n) => NotificationSettingsScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '04_notif_settings_youth.png',
      themeId: CyberelleThemeId.quantumBlue,
      isAr: true,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, n) => NotificationSettingsScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '05_notif_settings_premium.png',
      themeId: CyberelleThemeId.ramadanSerenity,
      isAr: true,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, n) => NotificationSettingsScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '06_notif_permission_denied.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      perm: NotificationPermissionStatus.denied,
      pushEnabled: false,
      builder: (a, n) => NotificationSettingsScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '07_notif_inbox_ar.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, n) => NotificationInboxScreen(appController: a, notificationController: n),
    );
    await shoot(
      file: '08_notif_safe_destination.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      perm: NotificationPermissionStatus.authorized,
      pushEnabled: true,
      builder: (a, _) => PostDetailScreen(
        post: samplePost,
        controller: DynamicPostsController(),
        isAr: a.isAr,
        strings: a.strings,
      ),
    );
  });
}
