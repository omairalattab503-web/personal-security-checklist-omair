import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_controller.dart';
import 'package:nexaryx_security/features/basirah/basirah_secret_store.dart';
import 'package:nexaryx_security/features/basirah/gemini_api_client.dart';
import 'package:nexaryx_security/features/learning/learning_hub_screen.dart';
import 'package:nexaryx_security/features/protection/protection_center_screen.dart';
import 'package:nexaryx_security/features/shell/app_shell.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() {
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final storiesRaw = File('assets/data/cybersecurity_stories.json').readAsStringSync();
    final storiesJson = jsonDecode(storiesRaw) as Map<String, dynamic>;
    stories = (storiesJson['stories'] as List)
        .map((e) => CyberStory.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  http.Response jsonUtf8(Map<String, dynamic> body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  Future<AppController> makeAppController({
    String displayName = '',
    NexaryxSkin skin = NexaryxSkin.instaLight,
    bool isAr = true,
  }) async {
    final repo = ProgressRepository();
    final c = AppController(
      bundle: bundle,
      stories: stories,
      repository: repo,
      initialState: await repo.load(),
    );
    await c.completeOnboarding();
    await c.setLanguage(isAr);
    await c.setSkin(skin);
    if (displayName.isNotEmpty) {
      await c.setDisplayName(displayName);
    }
    return c;
  }

  group('Phase 01 — Existing Theme & Identity Preservation', () {
    test('all 4 existing themes retain exact original color tokens and persist across restart', () async {
      // Exact preserved palette checks
      expect(NexaryxPalette.instaLight.surface, const Color(0xFFFFF9FC));
      expect(NexaryxPalette.instaLight.gold, const Color(0xFFD62976));
      expect(NexaryxPalette.instaLight.deepPurple, const Color(0xFF54247A));

      expect(NexaryxPalette.instaDark.surface, const Color(0xFF11091D));
      expect(NexaryxPalette.instaDark.panel, const Color(0xFF1C112E));
      expect(NexaryxPalette.instaDark.gold, const Color(0xFFF472B6));

      expect(NexaryxPalette.auroraViolet.surface, const Color(0xFF0B0918));
      expect(NexaryxPalette.auroraViolet.gold, const Color(0xFFB794F4));

      expect(NexaryxPalette.obsidianGold.surface, const Color(0xFF09090D));
      expect(NexaryxPalette.obsidianGold.gold, const Color(0xFFF2C97D));

      // Preserved typography families
      expect(NexaryxFontStyle.editorial.displayFamily, 'Alexandria');
      expect(NexaryxFontStyle.editorial.bodyFamily, 'IBMPlexSansArabic');
      expect(NexaryxFontStyle.editorial.labelFamily, 'Tajawal');
      expect(NexaryxTheme.englishFont, 'Inter');

      final repo = ProgressRepository();
      final c = AppController(
        bundle: bundle,
        stories: stories,
        repository: repo,
        initialState: await repo.load(),
      );

      for (final skin in NexaryxSkin.values) {
        await c.setSkin(skin);
        final reloaded = await repo.load();
        expect(NexaryxSkin.fromName(reloaded.skin), skin);
      }
    });
  });

  group('Phase 01 — Unified 5-Tab Navigation & Platform Integration', () {
    testWidgets('all 5 tabs work, preserve sub-tab content (258/9/5), BASIRAH, Protection honest states, and Profile', (tester) async {
      final appCtrl = await makeAppController(displayName: 'ملاك');
      final client = MockClient((req) async {
        if (req.method == 'GET') {
          return jsonUtf8({
            'models': [
              {
                'name': 'models/live-flash',
                'displayName': 'Live Flash',
                'supportedGenerationMethods': ['generateContent'],
              },
            ],
          });
        }
        return jsonUtf8({
          'candidates': [
            {
              'content': {
                'role': 'model',
                'parts': [
                  {'text': 'أهلاً ملاك! هذه نصيحة أمنية مخصصة.'},
                ],
              },
            },
          ],
        });
      });
      final basirah = BasirahController(
        appController: appCtrl,
        secretStore: InMemoryBasirahSecretStore(),
        apiClient: GeminiApiClient(client: client),
      );
      await basirah.init();

      await tester.pumpWidget(
        NexaryxApp(
          controller: appCtrl,
          basirahController: basirah,
          animateAmbient: false,
          skipIntro: true,
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 5 Phase 01 dock labels exist
      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('تعلّمي'), findsOneWidget);
      expect(find.text('بصيرة AI'), findsWidgets);
      expect(find.text('الحماية'), findsOneWidget);
      expect(find.text('حسابي'), findsOneWidget);

      // TAB 02: Learning Hub houses 258 lessons, 9 stories, and 5 guides
      await tester.tap(find.text('تعلّمي'));
      await tester.pumpAndSettle();
      expect(find.byType(LearningHubScreen), findsOneWidget);
      expect(find.text('المكتبة (258)'), findsOneWidget);
      expect(find.text('قصص (9)'), findsOneWidget);
      expect(find.text('الأدلة (5)'), findsOneWidget);

      await tester.tap(find.text('قصص (9)'));
      await tester.pumpAndSettle();
      expect(find.text('قصص اختراق من الواقع'), findsOneWidget);

      await tester.tap(find.text('الأدلة (5)'));
      await tester.pumpAndSettle();
      expect(find.text('لماذا يهمّك الأمان الرقمي؟'), findsOneWidget);

      // TAB 03: BASIRAH AI shows setup prompt when unconfigured
      await tester.tap(find.text('بصيرة AI').last);
      await tester.pumpAndSettle();
      expect(find.text('فعّلي بصيرة AI أولاً'), findsOneWidget);

      // Once verified, Tab 03 immediately renders live personalized chat
      expect(await basirah.testConnection(apiKeyOverride: 'VALID-KEY'), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('أهلاً ملاك! كيف أقدر أساعدك اليوم في رحلتك نحو الأمان الرقمي؟'), findsOneWidget);

      // TAB 04: Protection Center shows real awareness + active Cyber SOS + honest coming-soon link check
      await tester.tap(find.text('الحماية'));
      await tester.pumpAndSettle();
      expect(find.byType(ProtectionCenterScreen), findsOneWidget);
      expect(find.text('مؤشر الوعي الرقمي الشخصي'), findsOneWidget);
      expect(find.text('الطوارئ السيبرانية (Cyber SOS)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('فحص أمان الروابط'),
        220,
        scrollable: find.descendant(
          of: find.byType(ProtectionCenterScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('فحص أمان الروابط'), findsOneWidget);
      expect(find.text('قريباً'), findsOneWidget);

      // TAB 05: Profile & Settings keeps Developer & Cyber Guardian accessible
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      expect(find.text('حسابي والإعدادات'), findsOneWidget);

      basirah.dispose();
    });
  });

  group('Phase 01 — All 4 Themes × All 5 Tabs Responsive Check (320×568 @ 1.4x)', () {
    for (final skin in NexaryxSkin.values) {
      testWidgets('Zero overflow across all 5 tabs in theme ${skin.name}', (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;

        final isAr = skin != NexaryxSkin.obsidianGold;
        final appCtrl = await makeAppController(
          displayName: isAr ? 'ملاك' : 'Malak',
          skin: skin,
          isAr: isAr,
        );
        final basirah = BasirahController(
          appController: appCtrl,
          secretStore: InMemoryBasirahSecretStore(),
        );
        await basirah.init();

        await tester.pumpWidget(
          MaterialApp(
            locale: appCtrl.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: NexaryxTheme.build(skin, isAr: isAr),
            builder: (context, inner) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.4),
              ),
              child: AmbientMotionScope(
                enabled: false,
                child: inner ?? const SizedBox.shrink(),
              ),
            ),
            home: AppShell(
              controller: appCtrl,
              basirahController: basirah,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final labels = isAr
            ? ['الرئيسية', 'تعلّمي', 'بصيرة AI', 'الحماية', 'حسابي']
            : ['Home', 'Learning', 'BASIRAH', 'Protection', 'Profile'];

        for (final label in labels) {
          final target = find.text(label).last;
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on tab "$label" under theme ${skin.name}',
          );
        }

        basirah.dispose();
      });
    }
  });
}
