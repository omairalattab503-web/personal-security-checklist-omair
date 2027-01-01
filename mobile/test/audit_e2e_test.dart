import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/utils/link_launcher.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/core/widgets/nexaryx_markdown.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/update_manifest.dart';
import 'package:nexaryx_security/data/models/user_state.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/checklists/checklists_screen.dart';
import 'package:nexaryx_security/features/checklists/lesson_detail_screen.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/onboarding/onboarding_screen.dart';
import 'package:nexaryx_security/features/settings/settings_screen.dart';
import 'package:nexaryx_security/features/settings/theme_studio.dart';
import 'package:nexaryx_security/services/update_service.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NexaryxBundle bundle;

  setUpAll(() {
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Widget wrapResponsive({
    required Widget child,
    required bool isAr,
    required NexaryxSkin skin,
    double textScale = 1.4,
  }) {
    return MaterialApp(
      locale: Locale(isAr ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: NexaryxTheme.build(skin),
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

  group('Data Integrity (258-item library)', () {
    test('all 12 sections, 258 items, and 5 guides have valid bilingual content and priorities', () {
      const validPriorities = {'essential', 'optional', 'advanced'};
      expect(bundle.sections.length, 12);
      expect(bundle.totalItems, 258);
      expect(bundle.articles.length, 5);

      final seenSlugs = <String>{};
      final seenIds = <String>{};
      for (final section in bundle.sections) {
        expect(seenSlugs.add(section.slug), isTrue, reason: 'Duplicate slug ${section.slug}');
        expect(section.ar.title.trim().isNotEmpty, isTrue);
        expect(section.en.title.trim().isNotEmpty, isTrue);
        expect(section.checklist.isNotEmpty, isTrue);
        for (final item in section.checklist) {
          expect(seenIds.add(item.id), isTrue, reason: 'Duplicate item ID ${item.id}');
          expect(item.ar.point.trim().isNotEmpty, isTrue);
          expect(item.en.point.trim().isNotEmpty, isTrue);
          expect(item.ar.details.trim().isNotEmpty, isTrue);
          expect(item.en.details.trim().isNotEmpty, isTrue);
          expect(
            validPriorities.contains(item.priority.toLowerCase()),
            isTrue,
            reason: 'Invalid priority ${item.priority} on ${item.id}',
          );
        }
      }
      expect(seenIds.length, 258);
    });
  });

  group('Security Hardening (OWASP MASVS)', () {
    const validSha = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const baseRepo =
        'https://github.com/omairalattab503-web/personal-security-checklist-omair/';

    Map<String, dynamic> validManifestJson() => {
          'schemaVersion': 1,
          'app': 'nexaryx-security',
          'version': '1.0.10',
          'buildNumber': 110,
          'tag': 'mobile-v1.0.10',
          'releaseUrl': '${baseRepo}releases/tag/mobile-v1.0.10',
          'apks': {
            'arm64-v8a': {
              'url': '${baseRepo}releases/download/mobile-v1.0.10/NEXARYX-Security-arm64-v8a.apk',
              'sha256': validSha,
              'size': 20000000,
            },
          },
          'content': {
            'url': '${baseRepo}releases/download/mobile-v1.0.10/nexaryx_bundle.json',
            'sha256': validSha,
            'size': 300000,
          },
        };

    test('UpdateManifest rejects invalid schemaVersion, http URLs, userInfo, and oversized artifacts', () {
      final badSchema = validManifestJson()..['schemaVersion'] = 99;
      expect(UpdateManifest.tryParse(badSchema), isNull);

      final httpRelease = validManifestJson()
        ..['releaseUrl'] = 'http://github.com/omairalattab503-web/personal-security-checklist-omair/releases/tag/v1';
      expect(UpdateManifest.tryParse(httpRelease), isNull);

      final userInfoUrl = validManifestJson()
        ..['releaseUrl'] = 'https://user:pass@github.com/omairalattab503-web/personal-security-checklist-omair/';
      expect(UpdateManifest.tryParse(userInfoUrl), isNull);

      final oversized = validManifestJson();
      (oversized['apks'] as Map)['arm64-v8a']['size'] = UpdateArtifact.maxArtifactBytes + 1;
      oversized['content'] = null;
      expect(UpdateManifest.tryParse(oversized), isNull);

      final negative = validManifestJson();
      (negative['apks'] as Map)['arm64-v8a']['size'] = -1;
      negative['content'] = null;
      expect(UpdateManifest.tryParse(negative), isNull);
    });

    test('UpdateHttpService allows trusted redirect and rejects untrusted host, downgrade, loop, and oversized manifest', () async {
      // 1. Valid 302 redirect to objects.githubusercontent.com
      final okClient = MockClient.streaming((request, _) async {
        if (request.url.host == 'github.com') {
          return http.StreamedResponse(
            const Stream<List<int>>.empty(),
            302,
            headers: {'location': 'https://objects.githubusercontent.com/manifest/update.json'},
          );
        }
        final body = utf8.encode(jsonEncode(validManifestJson()));
        return http.StreamedResponse(Stream.value(body), 200, contentLength: body.length);
      });
      final okService = UpdateHttpService(client: okClient);
      final manifest = await okService.fetchManifest();
      expect(manifest, isNotNull);
      expect(manifest!.version, '1.0.10');
      okService.dispose();

      // 2. Untrusted redirect host rejected
      final evilHostClient = MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: {'location': 'https://evil.example.com/update.json'},
        );
      });
      final evilHostService = UpdateHttpService(client: evilHostClient);
      await expectLater(evilHostService.fetchManifest(), throwsA(isA<FormatException>()));
      evilHostService.dispose();

      // 3. HTTP downgrade redirect rejected
      final downgradeClient = MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: {'location': 'http://github.com/omairalattab503-web/personal-security-checklist-omair/update.json'},
        );
      });
      final downgradeService = UpdateHttpService(client: downgradeClient);
      await expectLater(downgradeService.fetchManifest(), throwsA(isA<FormatException>()));
      downgradeService.dispose();

      // 4. Redirect loop (> 5 hops) rejected
      final loopClient = MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: {'location': 'https://objects.githubusercontent.com/hop'},
        );
      });
      final loopService = UpdateHttpService(client: loopClient);
      await expectLater(loopService.fetchManifest(), throwsA(isA<FormatException>()));
      loopService.dispose();

      // 5. Oversized manifest (> 64 KB) rejected
      final hugeBody = List<int>.filled(UpdateHttpService.maxManifestBytes + 1024, 0x20);
      final hugeClient = MockClient.streaming((request, _) async {
        return http.StreamedResponse(Stream.value(hugeBody), 200);
      });
      final hugeService = UpdateHttpService(client: hugeClient);
      expect(await hugeService.fetchManifest(), isNull);
      hugeService.dispose();
    });

    test('LinkLauncher.isSafeExternalUrl strictly filters schemes, userInfo, control chars, and length', () {
      expect(LinkLauncher.isSafeExternalUrl('https://github.com/omairalattab503-web'), isTrue);
      expect(LinkLauncher.isSafeExternalUrl('http://example.com'), isTrue);
      expect(LinkLauncher.isSafeExternalUrl('mailto:test@example.com'), isTrue);

      expect(LinkLauncher.isSafeExternalUrl(''), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('javascript:alert(1)'), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('file:///etc/passwd'), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('data:text/html,<script>alert(1)</script>'), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('intent://scan/#Intent;end'), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('https://user:pass@example.com'), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('https://example.com/\nheader'), isFalse);
      expect(LinkLauncher.isSafeExternalUrl('https://example.com/${'a' * 2050}'), isFalse);
    });

    test('BackupCodec rejects oversized payloads, too many entries, invalid IDs, and control characters', () {
      final tooMany = List<String>.generate(BackupCodec.maxCollectionItems + 1, (i) => 'id-$i');
      expect(
        BackupCodec.tryDecode(jsonEncode({
          'app': 'nexaryx-security',
          'completed': tooMany,
          'ignored': <String>[],
          'bookmarks': <String>[],
        })),
        isNull,
      );

      expect(
        BackupCodec.tryDecode(jsonEncode({
          'app': 'nexaryx-security',
          'completed': ['a' * (BackupCodec.maxIdLength + 1)],
          'ignored': <String>[],
          'bookmarks': <String>[],
        })),
        isNull,
      );

      expect(
        BackupCodec.tryDecode(jsonEncode({
          'app': 'nexaryx-security',
          'completed': ['bad\nid'],
          'ignored': <String>[],
          'bookmarks': <String>[],
        })),
        isNull,
      );

      expect(
        BackupCodec.tryDecode('{"app":"nexaryx-security","pad":"${'x' * (BackupCodec.maxBytes + 10)}"}'),
        isNull,
      );
    });
  });

  group('End-to-End User Journey & Persistence', () {
    testWidgets('Full journey from Onboarding to Restart preserves all state', (tester) async {
      final repo = ProgressRepository();
      final controller = AppController(
        bundle: bundle,
        repository: repo,
        initialState: await repo.load(),
      );

      await tester.pumpWidget(
        NexaryxApp(controller: controller, animateAmbient: false, skipIntro: false),
      );
      await tester.pump(const Duration(milliseconds: 1250));
      await tester.pumpAndSettle();

      // Step 1: Complete 6-step personalized onboarding
      expect(controller.onboardingCompleted, isFalse);
      expect(find.text('مرحباً بك في CYBERELLE'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-continue-guest-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-launch-btn')));
      await tester.pumpAndSettle();
      expect(controller.onboardingCompleted, isTrue);

      // Step 2: Home Dashboard loaded
      expect(find.text('نبضك الأمني اليوم'), findsOneWidget);

      // Step 3: Navigate to unified Learning tab (TAB 02) & browse categories
      await tester.tap(find.text('تعلّمي'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('التصنيفات'));
      await tester.pumpAndSettle();
      expect(find.text(bundle.sections.first.ar.title), findsOneWidget);

      // Step 4: Switch back to lessons and search
      await tester.tap(find.textContaining('كل الدروس'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '2FA');
      await tester.pumpAndSettle();
      expect(find.textContaining('الدروس المطابقة'), findsOneWidget);

      // Step 5: Open first lesson detail (marks viewed)
      final hits = controller.searchItems('2FA');
      expect(hits.isNotEmpty, isTrue);
      final targetHit = hits.first;
      await tester.tap(find.text(targetHit.item.ar.point).first);
      await tester.pumpAndSettle();
      expect(controller.isItemViewed(targetHit.item.id), isTrue);

      // Step 6: Bookmark lesson & mark completed
      await tester.tap(find.byTooltip('حفظ بالمفضّلة'));
      await tester.pumpAndSettle();
      expect(controller.isItemBookmarked(targetHit.item.id), isTrue);

      await tester.ensureVisible(find.text('تمّت الخطوة — أحسنتِ'));
      await tester.tap(find.text('تمّت الخطوة — أحسنتِ'));
      await tester.pumpAndSettle();
      expect(controller.isCompleted(targetHit.item.id), isTrue);

      // Return from lesson details to shell
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Step 7: Navigate to Profile/Settings & check saved count + toggle dark mode
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      final settingsScroll = find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      ).first;
      await tester.scrollUntilVisible(
        find.text('استكشفي جميع الطوابع (20)'),
        280,
        scrollable: settingsScroll,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('استكشفي جميع الطوابع (20)')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('استكشفي جميع الطوابع (20)'));
      await tester.pumpAndSettle();
      final studioScroll = find.descendant(
        of: find.byType(Scaffold).last,
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      ).first;
      await tester.scrollUntilVisible(
        find.text('الوضع الليلي'),
        220,
        scrollable: studioScroll,
      );
      await tester.ensureVisible(find.text('الوضع الليلي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الوضع الليلي'));
      await tester.pumpAndSettle();
      // Preview stays isolated until Apply is tapped
      expect(controller.skin, NexaryxSkin.instaLight);
      await tester.tap(find.byKey(const ValueKey('theme-studio-apply-btn')));
      await tester.pumpAndSettle();
      expect(controller.skin, NexaryxSkin.instaDark);
      expect(controller.themeMode, ThemeMode.dark);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('1 عنصر محفوظ'), 280, scrollable: settingsScroll);
      expect(find.text('1 عنصر محفوظ'), findsOneWidget);

      // Step 8: Simulate app restart with a brand-new AppController from persisted SharedPreferences
      final restartedRepo = ProgressRepository();
      final restartedController = AppController(
        bundle: bundle,
        repository: restartedRepo,
        initialState: await restartedRepo.load(),
      );
      expect(restartedController.onboardingCompleted, isTrue);
      expect(restartedController.isItemViewed(targetHit.item.id), isTrue);
      expect(restartedController.isItemBookmarked(targetHit.item.id), isTrue);
      expect(restartedController.isCompleted(targetHit.item.id), isTrue);
      expect(restartedController.skin, NexaryxSkin.instaDark);
      expect(restartedController.themeMode, ThemeMode.dark);
    });
  });

  group('Responsive & Accessibility (320x568, TextScaler 1.4)', () {
    for (final isAr in [true, false]) {
      final langLabel = isAr ? 'AR RTL' : 'EN LTR';
      final skin = isAr ? NexaryxSkin.instaLight : NexaryxSkin.instaDark;

      testWidgets('Zero overflow on Onboarding ($langLabel)', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = ProgressRepository();
        final controller = AppController(
          bundle: bundle,
          repository: repo,
          initialState: await repo.load(),
        );
        await controller.setLanguage(isAr);
        await controller.setSkin(skin);

        await tester.pumpWidget(
          wrapResponsive(
            isAr: isAr,
            skin: skin,
            child: OnboardingScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Onboarding overflow ($langLabel)');
      });

      testWidgets('Zero overflow on Home, Library, Lesson, Settings & Studio ($langLabel)', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = ProgressRepository();
        final controller = AppController(
          bundle: bundle,
          repository: repo,
          initialState: await repo.load(),
        );
        await controller.setLanguage(isAr);
        await controller.setSkin(skin);
        final failures = <String>[];

        Future<void> check(String name, Widget child) async {
          await tester.pumpWidget(wrapResponsive(isAr: isAr, skin: skin, child: child));
          await tester.pumpAndSettle();
          final ex = tester.takeException();
          if (ex != null) failures.add('$name: $ex');
        }

        await check(
          'Home',
          HomeScreen(
            controller: controller,
            onOpenChecklistsTab: () {},
            onOpenSection: (_, {highlightItemId}) {},
            onOpenLesson: (_, __) {},
            onOpenArticle: (_) {},
            onOpenProfileTab: () {},
          ),
        );
        await check(
          'Checklists',
          ChecklistsScreen(
            controller: controller,
            onOpenSection: (_, {highlightItemId}) {},
            onOpenLesson: (_, __) {},
          ),
        );
        final sec = bundle.sections.first;
        final item = sec.checklist.first;
        await check(
          'LessonDetail',
          LessonDetailScreen(
            controller: controller,
            section: sec,
            item: item,
            onInternalRoute: (_) {},
          ),
        );
        await check(
          'Settings',
          SettingsScreen(
            controller: controller,
            onOpenSection: (_, {highlightItemId}) {},
            onOpenLesson: (_, __) {},
            onOpenArticle: (_) {},
          ),
        );
        await check(
          'ThemeStudio',
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ThemeSkinGrid(controller: controller),
                  const SizedBox(height: 16),
                  FontStyleGrid(controller: controller),
                ],
              ),
            ),
          ),
        );
        expect(failures, isEmpty, reason: failures.join('\n'));
      });
    }
  });

  group('NexaryxMarkdown Lifecycle', () {
    testWidgets('Handles internal route taps, updates data cleanly, and disposes recognizers', (tester) async {
      String? tappedRoute;

      Widget buildMd(String content) => MaterialApp(
            theme: NexaryxTheme.build(NexaryxSkin.instaLight),
            home: Scaffold(
              body: NexaryxMarkdown(
                data: content,
                onInternalRoute: (route) => tappedRoute = route,
              ),
            ),
          );

      await tester.pumpWidget(
        buildMd('[Auth](/checklist/authentication)\n\nSee also [Example](https://example.com).'),
      );
      await tester.pumpAndSettle();

      final authFinder = find.textContaining('Auth', findRichText: true).first;
      await tester.tapAt(tester.getTopLeft(authFinder) + const Offset(10, 10));
      await tester.pump();
      expect(tappedRoute, '/checklist/authentication');

      await tester.pumpWidget(buildMd('Updated **content** with [Guide](/article/short-list).'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
