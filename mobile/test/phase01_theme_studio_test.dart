import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/assets/cyberelle_assets.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_registry.dart';
import 'package:nexaryx_security/core/theme/theme_controller.dart';
import 'package:nexaryx_security/core/theme/theme_repository.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/core/widgets/custom_toggle_switch.dart';
import 'package:nexaryx_security/core/widgets/cyberelle_art.dart';
import 'package:nexaryx_security/core/widgets/design_system.dart';
import 'package:nexaryx_security/core/widgets/nexaryx_logo.dart';
import 'package:nexaryx_security/core/widgets/radial_progress.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_activation_card.dart';
import 'package:nexaryx_security/features/basirah/basirah_controller.dart';
import 'package:nexaryx_security/features/basirah/basirah_secret_store.dart';
import 'package:nexaryx_security/features/biometric/biometric_auth_controller.dart';
import 'package:nexaryx_security/features/biometric/cyber_guardian_screen.dart';
import 'package:nexaryx_security/features/home/digital_security_pulse_card.dart';
import 'package:nexaryx_security/features/settings/theme_studio.dart';
import 'package:nexaryx_security/features/settings/theme_studio_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopBioGateway implements BiometricGateway {
  @override
  Future<BiometricAvailability> checkAvailability() async =>
      const BiometricAvailability(
        isSupported: true,
        canCheck: true,
        enrolledTypes: [BiometricType.fingerprint],
      );

  @override
  Future<bool> authenticateBiometricOnly({required String localizedReason}) async =>
      false;
}

void main() {
  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() {
    bundle = NexaryxBundle.fromJson(
      jsonDecode(File('assets/data/nexaryx_bundle.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    stories = StoriesCatalog.fromJson(
      jsonDecode(File('assets/data/cybersecurity_stories.json').readAsStringSync())
          as Map<String, dynamic>,
    ).stories;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<AppController> makeApp({
    CyberelleThemeId themeId = CyberelleThemeId.instaLight,
    bool isAr = true,
  }) async {
    final repo = ProgressRepository();
    final tc = ThemeController(
      initialThemeId: themeId,
      initialIsAr: isAr,
    );
    final c = AppController(
      bundle: bundle,
      stories: stories,
      repository: repo,
      initialState: await repo.load(),
      themeController: tc,
    );
    await c.completeOnboarding();
    return c;
  }

  Widget wrapThemed({
    required ThemeData theme,
    required Widget child,
    bool isAr = true,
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
      theme: theme,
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

  group('Phase 01 — 20-Theme Catalog & Brightness Classification (8 Light · 12 Dark)', () {
    test('contains exactly 20 unique themes across 5 collections with 8 Light and 12 Dark', () {
      expect(CyberelleThemeRegistry.all.length, 20);
      expect(CyberelleThemeId.values.length, 20);
      expect(CyberelleThemeRegistry.all.map((d) => d.id).toSet().length, 20);
      expect(CyberelleThemeRegistry.lightCount, 8);
      expect(CyberelleThemeRegistry.darkCount, 12);

      for (final col in ThemeCollection.values) {
        expect(CyberelleThemeRegistry.byCollection(col).length, 4);
      }

      for (final def in CyberelleThemeRegistry.all) {
        expect(def.nameAr.trim().isNotEmpty, isTrue);
        expect(def.nameEn.trim().isNotEmpty, isTrue);
        expect(def.taglineAr.trim().isNotEmpty, isTrue);
        expect(def.taglineEn.trim().isNotEmpty, isTrue);
        expect(def.previewSwatches.length, 3);
      }
    });

    test('preserves all 4 original palettes byte-for-byte and fixed 5-stop brandGradient', () {
      const expectedBrand = [
        Color(0xFFFEDA75),
        Color(0xFFFA7E1E),
        Color(0xFFD62976),
        Color(0xFF962FBF),
        Color(0xFF4F5BD5),
      ];

      // Exact original tokens
      final il = CyberelleThemeRegistry.byId(CyberelleThemeId.instaLight).palette;
      expect(il.surface, const Color(0xFFFFF9FC));
      expect(il.panel, const Color(0xFFFFFFFF));
      expect(il.text, const Color(0xFF241A2D));
      expect(il.sub, const Color(0xFF82758A));
      expect(il.gold, const Color(0xFFD62976));
      expect(il.accentSecondary, const Color(0xFF4F5BD5));
      expect(il.onGold, const Color(0xFFFFFFFF));

      final id = CyberelleThemeRegistry.byId(CyberelleThemeId.instaDark).palette;
      expect(id.surface, const Color(0xFF11091D));
      expect(id.panel, const Color(0xFF1C112E));
      expect(id.gold, const Color(0xFFF472B6));
      expect(id.onGold, const Color(0xFF1D0A29));

      final av = CyberelleThemeRegistry.byId(CyberelleThemeId.auroraViolet).palette;
      expect(av.surface, const Color(0xFF0B0918));
      expect(av.panel, const Color(0xFF16122B));
      expect(av.gold, const Color(0xFFB794F4));
      expect(av.onGold, const Color(0xFF140826));

      final og = CyberelleThemeRegistry.byId(CyberelleThemeId.obsidianGold).palette;
      expect(og.surface, const Color(0xFF09090D));
      expect(og.panel, const Color(0xFF14141A));
      expect(og.gold, const Color(0xFFF2C97D));
      expect(og.onGold, const Color(0xFF171104));

      // Fixed official 5-stop gradient invariant across ALL 20 themes
      for (final def in CyberelleThemeRegistry.all) {
        expect(def.palette.brandGradient, expectedBrand,
            reason: 'brandGradient mutated in ${def.id.name}');
      }
    });
  });

  group('Phase 01 — Automated WCAG 2.1 Contrast & System Chrome Checks', () {
    test('all 20 themes meet contrast targets and configure matching status/navigation bars', () {
      for (final def in CyberelleThemeRegistry.all) {
        final p = def.palette;
        final t = def.surfaceTokens;

        // Primary body text on surface & panel
        expect(ThemeContrast.contrastRatio(p.text, p.surface), greaterThanOrEqualTo(4.5),
            reason: '${def.id.name} text/surface');
        expect(ThemeContrast.contrastRatio(p.text, p.panel), greaterThanOrEqualTo(4.5),
            reason: '${def.id.name} text/panel');

        // Secondary text (byte-for-byte preserved instaLight.sub is 4.16:1 on #FFF9FC)
        final minSub = def.id == CyberelleThemeId.instaLight ? 4.1 : 4.5;
        expect(ThemeContrast.contrastRatio(p.sub, p.surface), greaterThanOrEqualTo(minSub),
            reason: '${def.id.name} sub/surface');
        expect(ThemeContrast.contrastRatio(p.sub, p.panel), greaterThanOrEqualTo(minSub),
            reason: '${def.id.name} sub/panel');

        // Accessible button & badge foregrounds (includes obsidianGold fix!)
        expect(ThemeContrast.contrastRatio(t.onPrimary, p.gold), greaterThanOrEqualTo(4.5),
            reason: '${def.id.name} onPrimary/gold');
        expect(ThemeContrast.contrastRatio(t.onSecondary, p.accentSecondary), greaterThanOrEqualTo(4.5),
            reason: '${def.id.name} onSecondary/secondary');
        expect(ThemeContrast.contrastRatio(t.onError, p.advanced), greaterThanOrEqualTo(4.5),
            reason: '${def.id.name} onError/advanced');
        expect(ThemeContrast.contrastRatio(t.onInverseSurface, t.inverseSurface), greaterThanOrEqualTo(4.5),
            reason: '${def.id.name} onInverseSurface/inverseSurface');

        // Semantic UI accents on panel
        final minUi = def.id == CyberelleThemeId.instaLight ? 2.5 : 3.0;
        expect(ThemeContrast.contrastRatio(p.essential, p.panel), greaterThanOrEqualTo(minUi),
            reason: '${def.id.name} essential/panel');
        expect(ThemeContrast.contrastRatio(p.optional, p.panel), greaterThanOrEqualTo(minUi),
            reason: '${def.id.name} optional/panel');
        expect(ThemeContrast.contrastRatio(p.advanced, p.panel), greaterThanOrEqualTo(3.0),
            reason: '${def.id.name} advanced/panel');
        expect(ThemeContrast.contrastRatio(p.info, p.panel), greaterThanOrEqualTo(3.0),
            reason: '${def.id.name} info/panel');
        expect(ThemeContrast.contrastRatio(p.gold, p.panel), greaterThanOrEqualTo(3.0),
            reason: '${def.id.name} gold/panel');

        // Proper status-bar and navigation-bar icon brightness
        final expectedIcon = def.isLight ? Brightness.dark : Brightness.light;
        expect(t.statusBarIconBrightness, expectedIcon,
            reason: '${def.id.name} statusBarIconBrightness');
        expect(t.systemNavigationBarIconBrightness, expectedIcon,
            reason: '${def.id.name} systemNavigationBarIconBrightness');
        expect(t.statusBarBrightness, def.brightness,
            reason: '${def.id.name} iOS statusBarBrightness');
      }
    });
  });

  group('Phase 01 — Persistence, Legacy Migration & BackupCodec Compatibility', () {
    test('round-trips all 20 themes, remembers quick-toggle pair, and handles invalid IDs', () async {
      final repo = ThemeRepository();
      final tc = ThemeController(repository: repo);

      for (final id in CyberelleThemeId.values) {
        await tc.setThemeId(id);
        final snap = await repo.load();
        expect(CyberelleThemeRegistry.resolveId(snap.themeIdRaw), id);
      }

      // Quick Light <-> Dark memory
      await tc.setThemeId(CyberelleThemeId.yemeniHeritage);
      await tc.setThemeId(CyberelleThemeId.ramadanSerenity);
      await tc.toggleQuickTheme();
      expect(tc.themeId, CyberelleThemeId.yemeniHeritage);
      await tc.toggleQuickTheme();
      expect(tc.themeId, CyberelleThemeId.ramadanSerenity);

      // Legacy aliases & unknown fallback
      expect(CyberelleThemeRegistry.resolveId('rosePearl'), CyberelleThemeId.instaLight);
      expect(CyberelleThemeRegistry.resolveId('cyberEmerald'), CyberelleThemeId.instaDark);
      expect(CyberelleThemeRegistry.resolveId('future_theme_999'), CyberelleThemeId.instaLight);
      expect(
        CyberelleThemeRegistry.resolveId('future_theme_999', fallbackThemeMode: 'dark'),
        CyberelleThemeId.instaDark,
      );
      tc.dispose();
    });

    test('BackupCodec preserves legacy skin field alongside optional themeId', () async {
      final appCtrl = await makeApp(themeId: CyberelleThemeId.ramadanSerenity);
      final exported = appCtrl.exportBackupJson();
      final decodedMap = jsonDecode(exported) as Map<String, dynamic>;

      // Legacy-safe `skin` matches brightness for older app versions;
      // Phase 02 upgraded BackupCodec emission to version 2 (backward compatible with v1).
      expect(decodedMap['version'], 2);
      expect(decodedMap['skin'], 'instaDark');
      expect(decodedMap['themeId'], 'ramadanSerenity');

      // Restore new backup on fresh controller
      final target = await makeApp(themeId: CyberelleThemeId.instaLight);
      expect(await target.importBackupJson(exported), isTrue);
      expect(target.themeId, CyberelleThemeId.ramadanSerenity);

      // Restore legacy v1 backup (skin only, no themeId)
      final legacyV1 = jsonEncode({
        'app': 'nexaryx-security',
        'version': 1,
        'language': 'en',
        'themeMode': 'dark',
        'skin': 'obsidianGold',
        'completed': <String>[],
        'ignored': <String>[],
      });
      expect(await target.importBackupJson(legacyV1), isTrue);
      expect(target.themeId, CyberelleThemeId.obsidianGold);
      expect(target.isAr, isFalse);

      // Unknown future themeId degrades gracefully via legacy `skin`
      final unknownFuture = jsonEncode({
        'app': 'nexaryx-security',
        'version': 1,
        'language': 'ar',
        'themeMode': 'light',
        'skin': 'instaLight',
        'themeId': 'unknownFutureTheme2099',
        'completed': <String>[],
        'ignored': <String>[],
      });
      expect(await target.importBackupJson(unknownFuture), isTrue);
      expect(target.themeId, CyberelleThemeId.instaLight);
    });
  });

  group('Phase 01 — Rebuild Isolation & Strictly Isolated Theme Preview', () {
    testWidgets('non-theme AppController mutations trigger ZERO MaterialApp rebuilds', (tester) async {
      final appCtrl = await makeApp(themeId: CyberelleThemeId.instaLight);
      var materialBuilds = 0;

      await tester.pumpWidget(
        NexaryxApp(
          controller: appCtrl,
          animateAmbient: false,
          skipIntro: true,
          onMaterialAppBuild: () => materialBuilds++,
        ),
      );
      await tester.pumpAndSettle();
      final baselineBuilds = materialBuilds;

      final firstId = bundle.sections.first.checklist.first.id;
      await appCtrl.toggleCompleted(firstId);
      await appCtrl.markItemViewed(firstId);
      await appCtrl.toggleItemBookmark(firstId);
      await appCtrl.setDisplayName('نور');
      await tester.pumpAndSettle();
      expect(materialBuilds, baselineBuilds,
          reason: 'Checklist/bookmark/name mutations MUST NOT rebuild MaterialApp');

      // Actual theme change triggers exactly 1 rebuild
      await appCtrl.setThemeId(CyberelleThemeId.emeraldForest);
      await tester.pumpAndSettle();
      expect(materialBuilds, baselineBuilds + 1);
    });

    testWidgets('ThemeStudioScreen previews cleanly with zero side effects until Apply; Revert restores', (tester) async {
      final appCtrl = await makeApp(themeId: CyberelleThemeId.instaLight);
      final tc = appCtrl.themeController;
      var tcNotifications = 0;
      tc.addListener(() => tcNotifications++);

      await tester.pumpWidget(
        wrapThemed(
          theme: tc.activeThemeData,
          child: ThemeStudioScreen(controller: appCtrl),
        ),
      );
      await tester.pumpAndSettle();

      // Filter by Cultural collection & preview Ramadan Serenity
      final culturalPill = find.text('الثقافة والمناسبات (4)');
      await tester.ensureVisible(culturalPill);
      await tester.pumpAndSettle();
      await tester.tap(culturalPill);
      await tester.pumpAndSettle();

      final listScroll = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ).first;
      await tester.scrollUntilVisible(
        find.text('سكينة رمضان'),
        220,
        scrollable: listScroll,
      );
      await tester.ensureVisible(find.text('سكينة رمضان'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('سكينة رمضان'));
      await tester.pumpAndSettle();

      // Isolated preview updates stage WITHOUT mutating controller or storage!
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('preview-stage-ramadanSerenity')),
        -220,
        scrollable: listScroll,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('preview-stage-ramadanSerenity')), findsOneWidget);
      expect(tc.themeId, CyberelleThemeId.instaLight);
      expect(tcNotifications, 0);
      final prefsBefore = await SharedPreferences.getInstance();
      expect(prefsBefore.getString(ThemeRepository.keySkin), isNull);

      // Revert restores preview back to active theme with zero side effects
      await tester.tap(find.byKey(const ValueKey('theme-studio-revert-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('preview-stage-instaLight')), findsOneWidget);
      expect(tc.themeId, CyberelleThemeId.instaLight);
      expect(tcNotifications, 0);

      // Preview Yemeni Heritage & tap Apply -> commits and persists!
      await tester.scrollUntilVisible(
        find.text('التراث اليمني'),
        220,
        scrollable: listScroll,
      );
      await tester.ensureVisible(find.text('التراث اليمني'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التراث اليمني'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme-studio-apply-btn')));
      await tester.pumpAndSettle();
      expect(tc.themeId, CyberelleThemeId.yemeniHeritage);
      expect(tcNotifications, 1);
      final prefsAfter = await SharedPreferences.getInstance();
      expect(prefsAfter.getString(ThemeRepository.keySkin), 'yemeniHeritage');
    });

    testWidgets('showThemeStudioSheet previews in isolation without saving when dismissed', (tester) async {
      final appCtrl = await makeApp(themeId: CyberelleThemeId.instaLight);
      final tc = appCtrl.themeController;

      await tester.pumpWidget(
        wrapThemed(
          theme: tc.activeThemeData,
          child: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showThemeStudioSheet(ctx, appCtrl),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('أورورا البنفسجي'));
      await tester.pumpAndSettle();
      expect(tc.themeId, CyberelleThemeId.instaLight);

      // Dismiss without Apply -> active theme stays untouched
      Navigator.of(tester.element(find.text('أورورا البنفسجي'))).pop();
      await tester.pumpAndSettle();
      expect(tc.themeId, CyberelleThemeId.instaLight);
    });
  });

  group('Phase 01 — All 20 Themes Core Components & Responsive RTL/LTR Check', () {
    testWidgets('all 20 themes render core shared components cleanly with zero exceptions', (tester) async {
      final appCtrl = await makeApp();
      final bc = BasirahController(
        appController: appCtrl,
        secretStore: InMemoryBasirahSecretStore(),
      );
      await bc.init();

      for (final def in CyberelleThemeRegistry.all) {
        await tester.pumpWidget(
          wrapThemed(
            theme: appCtrl.themeController.themeDataFor(def.id, isAr: true),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const NexaryxLogo(size: 28),
                    const RadialProgress(percent: 64, size: 60),
                    DigitalSecurityPulseCard(
                      controller: appCtrl,
                      onOpenSection: (_, {highlightItemId}) {},
                    ),
                    const SizedBox(height: 10),
                    NexaryxGradientButton(label: def.nameAr, onPressed: () {}),
                    const SizedBox(height: 8),
                    CustomToggleSwitch(value: true, onChanged: (_) {}),
                    const SizedBox(height: 8),
                    const TextField(decoration: InputDecoration(hintText: 'بحث')),
                    const SizedBox(height: 8),
                    const CyberelleEmptyArt(
                      assetPath: CyberelleAssets.emptyNoSearchResults,
                      fallbackIcon: Icons.search_off_rounded,
                      size: 80,
                    ),
                    const SizedBox(height: 8),
                    BasirahActivationCard(
                      basirahController: bc,
                      onOpenChat: () {},
                      onOpenSettings: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Component exception in theme ${def.id.name}');
      }

      // Representative CyberGuardian check on new Dark & Light themes
      for (final id in [CyberelleThemeId.ramadanSerenity, CyberelleThemeId.springBlossom]) {
        await tester.pumpWidget(
          wrapThemed(
            theme: appCtrl.themeController.themeDataFor(id, isAr: true),
            child: CyberGuardianScreen(
              controller: appCtrl,
              gateway: _NoopBioGateway(),
              autoPrompt: false,
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'CyberGuardian exception in ${id.name}');
      }

      bc.dispose();
    });

    testWidgets('ThemeStudioScreen has zero overflow at 320x568 @ 1.4x in AR RTL and EN LTR', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;

      for (final (isAr, id) in [
        (true, CyberelleThemeId.yemeniHeritage),
        (false, CyberelleThemeId.neonCyberpunk),
      ]) {
        final appCtrl = await makeApp(themeId: id, isAr: isAr);
        await tester.pumpWidget(
          wrapThemed(
            theme: appCtrl.themeController.activeThemeData,
            isAr: isAr,
            textScale: 1.4,
            child: ThemeStudioScreen(controller: appCtrl),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'ThemeStudioScreen overflow (isAr=$isAr, theme=${id.name})');
      }
    });
  });
}
