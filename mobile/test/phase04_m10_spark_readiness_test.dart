import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/capabilities/service_capabilities.dart';
import 'package:nexaryx_security/core/l10n/app_strings.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/features/notifications/notification_controller.dart';
import 'package:nexaryx_security/features/publishing/dynamic_posts_controller.dart';
import 'package:nexaryx_security/features/publishing/post_detail_screen.dart';
import 'package:nexaryx_security/features/publishing/publishing_models.dart';
import 'package:nexaryx_security/features/publishing/publishing_repository.dart';
import 'package:nexaryx_security/features/publishing/widgets/home_latest_posts_section.dart';
import 'package:nexaryx_security/features/publishing/widgets/post_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

PublishedPost _textOnlyPost({
  String id = 'text-1',
  PublishedContentType type = PublishedContentType.article,
  PublishedAlertSeverity? severity,
}) {
  return PublishedPost(
    id: id,
    slug: 'recognizing-phishing-messages',
    contentType: type,
    alertSeverity: severity,
    titleAr: 'كيف تميّزين رسائل التصيّد الاحتيالي قبل النقر؟',
    titleEn: 'How to Recognize Phishing Messages Before You Tap',
    summaryAr: 'دليل عملي ومبسّط لحماية بياناتك الشخصية ورموز التحقق.',
    summaryEn: 'A practical guide to spotting deceptive messages and protecting OTP codes.',
    blocksAr: const [
      PostContentBlock(type: PostBlockType.heading, level: 2, text: 'أبرز العلامات'),
      PostContentBlock(
        type: PostBlockType.paragraph,
        text: 'تعتمد رسائل التصيّد على الاستعجال والخوف لدفعكِ إلى فتح رابط مزيّف.',
      ),
      PostContentBlock(
        type: PostBlockType.calloutWarning,
        title: 'قاعدة ذهبية',
        text: 'لا تشاركي رمز التحقق المؤقت مع أي جهة.',
      ),
      PostContentBlock(
        type: PostBlockType.linkCard,
        title: 'دليل CISA',
        url: 'https://www.cisa.gov/secure-our-world/recognize-and-report-phishing',
      ),
    ],
    blocksEn: const [
      PostContentBlock(type: PostBlockType.heading, level: 2, text: 'Common Signs'),
      PostContentBlock(
        type: PostBlockType.paragraph,
        text: 'Phishing relies on urgency to push you into opening deceptive links.',
      ),
      PostContentBlock(
        type: PostBlockType.calloutWarning,
        title: 'Golden Rule',
        text: 'Never share your one-time verification code.',
      ),
      PostContentBlock(
        type: PostBlockType.linkCard,
        title: 'CISA Guide',
        url: 'https://www.cisa.gov/secure-our-world/recognize-and-report-phishing',
      ),
    ],
    categoryId: 'phishing-awareness',
    tagIds: const ['phishing', 'privacy'],
    authorDisplayName: 'م. عمير العطاب',
    featured: true,
    readingTimeMin: 3,
    publishedAt: DateTime.utc(2027, 1, 2),
  );
}

Widget _wrap({
  required Widget child,
  required bool isAr,
  required CyberelleThemeId themeId,
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: Locale(isAr ? 'ar' : 'en'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: NexaryxTheme.buildForId(themeId, isAr: isAr),
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: AmbientMotionScope(
        enabled: false,
        child: inner ?? const SizedBox.shrink(),
      ),
    ),
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 04 M10-A — Centralized Service Capability Registry', () {
    test('evaluates all 5 ServiceAvailability states honestly without hardcoding Spark', () {
      // 1. Offline / unconfigured state
      final offlineReg = ServiceCapabilityRegistry.evaluate(
        firebaseReady: false,
        authConfigured: false,
        hasSignedInUser: false,
        syncEnabled: false,
        basirahConfigured: false,
        biometricAvailable: false,
        postsGatewayAvailable: false,
        postsStatus: PostsLoadStatus.initial,
        pushGatewayAvailable: false,
        inboxGatewayAvailable: false,
        inboxStatus: NotificationInboxStatus.offline,
        privateMediaConfigured: false,
      );
      expect(offlineReg[CyberelleService.offlineLibrary].status,
          ServiceAvailability.available);
      expect(offlineReg[CyberelleService.firebaseAuth].status,
          ServiceAvailability.awaitingConfiguration);
      expect(offlineReg[CyberelleService.cloudSync].status,
          ServiceAvailability.offline);
      expect(offlineReg[CyberelleService.publicPosts].status,
          ServiceAvailability.awaitingConfiguration);
      expect(offlineReg[CyberelleService.publicPosts].requiresProductionActivation,
          isTrue);
      expect(offlineReg[CyberelleService.cyberGuardian].status,
          ServiceAvailability.temporarilyUnavailable);
      expect(offlineReg[CyberelleService.privateMedia].status,
          ServiceAvailability.awaitingConfiguration);

      // 2. Full production-ready state
      final liveReg = ServiceCapabilityRegistry.evaluate(
        firebaseReady: true,
        authConfigured: true,
        hasSignedInUser: true,
        syncEnabled: true,
        basirahConfigured: true,
        biometricAvailable: true,
        postsGatewayAvailable: true,
        postsStatus: PostsLoadStatus.ready,
        pushGatewayAvailable: true,
        inboxGatewayAvailable: true,
        inboxStatus: NotificationInboxStatus.ready,
        privateMediaConfigured: true,
      );
      for (final svc in CyberelleService.values) {
        expect(liveReg[svc].isOperational, isTrue,
            reason: 'Expected $svc to be available when fully configured');
      }

      // 3. Error / temporarily unavailable state
      final errReg = ServiceCapabilityRegistry.evaluate(
        firebaseReady: true,
        authConfigured: true,
        hasSignedInUser: false,
        syncEnabled: false,
        basirahConfigured: true,
        biometricAvailable: true,
        postsGatewayAvailable: true,
        postsStatus: PostsLoadStatus.error,
        postsError: PublishingFailure.unknown,
        pushGatewayAvailable: true,
        inboxGatewayAvailable: true,
        inboxStatus: NotificationInboxStatus.error,
        privateMediaConfigured: false,
      );
      expect(errReg[CyberelleService.publicPosts].status,
          ServiceAvailability.failed);
      expect(errReg[CyberelleService.pushNotifications].status,
          ServiceAvailability.temporarilyUnavailable);
      expect(errReg[CyberelleService.cloudSync].status,
          ServiceAvailability.awaitingConfiguration);
    });
  });

  group('Phase 04 M10-A — Text-Only Posts Polish Across Themes & 320px Width', () {
    testWidgets('renders coverless text posts cleanly across light, dark, youth, seasonal, and obsidian themes', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;

      final article = _textOnlyPost();
      final alert = _textOnlyPost(
        id: 'alert-1',
        type: PublishedContentType.securityAlert,
        severity: PublishedAlertSeverity.warning,
      );
      final ctrl = DynamicPostsController(
        gateway: InMemoryPublishingGateway(
          posts: [article, alert],
          categories: PublishingCategory.defaultFallbackCategories,
        ),
      );
      addTearDown(ctrl.dispose);
      await ctrl.init();

      for (final cfg in [
        (CyberelleThemeId.instaLight, true),
        (CyberelleThemeId.instaDark, false),
        (CyberelleThemeId.quantumBlue, true),
        (CyberelleThemeId.springBlossom, false),
        (CyberelleThemeId.obsidianGold, true),
      ]) {
        await tester.pumpWidget(_wrap(
          isAr: cfg.$2,
          themeId: cfg.$1,
          textScale: 1.3,
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                HomeLatestPostsSection(
                  controller: ctrl,
                  isAr: cfg.$2,
                  strings: AppStrings(cfg.$2),
                  onOpenPost: (_) {},
                  onOpenFeed: () {},
                ),
                const SizedBox(height: 12),
                PublishedPostCard(
                  post: article,
                  isAr: cfg.$2,
                  strings: AppStrings(cfg.$2),
                  bookmarked: false,
                  onTap: () {},
                  onToggleBookmark: () {},
                  categoryLabel: cfg.$2 ? 'التوعية بالتصيد' : 'Phishing',
                ),
                const SizedBox(height: 12),
                PublishedPostCard(
                  post: alert,
                  isAr: cfg.$2,
                  strings: AppStrings(cfg.$2),
                  bookmarked: true,
                  onTap: () {},
                  onToggleBookmark: () {},
                ),
              ],
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.broken_image_outlined), findsNothing);
        expect(tester.takeException(), isNull,
            reason: 'Layout exception on ${cfg.$1} isAr=${cfg.$2}');
      }

      // PostDetailScreen text-only rendering (Arabic RTL)
      await tester.pumpWidget(_wrap(
        isAr: true,
        themeId: CyberelleThemeId.instaDark,
        textScale: 1.2,
        child: PostDetailScreen(
          post: alert,
          controller: ctrl,
          isAr: true,
          strings: const AppStrings(true),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('كيف تميّزين رسائل التصيّد الاحتيالي قبل النقر؟'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Phase 04 M10-A — Static Release Hardening Guards', () {
    test('zero raw print() calls and zero backend secrets exist in lib/', () {
      final printRe = RegExp(r'\bprint\s*\(');
      final violations = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final src = entity.readAsStringSync();
          if (printRe.hasMatch(src)) violations.add('print(): ${entity.path}');
          if (src.contains('CLOUDINARY_API_SECRET') ||
              src.contains('BEGIN PRIVATE KEY')) {
            violations.add('secret: ${entity.path}');
          }
        }
      }
      expect(violations, isEmpty, reason: violations.join(', '));
    });

    test('configure_android.py enforces allowBackup=false and FLAG_SECURE hooks', () {
      final py = File('scripts/configure_android.py').readAsStringSync();
      expect(py.contains('("android:allowBackup", "false")'), isTrue);
      expect(py.contains('FLAG_SECURE'), isTrue);
    });
  });
}
