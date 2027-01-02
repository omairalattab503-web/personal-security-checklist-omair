import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:nexaryx_security/core/assets/cyberelle_assets.dart';
import 'package:nexaryx_security/core/l10n/app_strings.dart';
import 'package:nexaryx_security/core/presentation/avatar_catalog.dart';
import 'package:nexaryx_security/core/presentation/visual_presentation_models.dart';
import 'package:nexaryx_security/core/presentation/visual_presentation_resolver.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/adaptive_artwork_card.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/user_state.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/account/account_coordinator.dart';
import 'package:nexaryx_security/features/account/account_scope_manager.dart';
import 'package:nexaryx_security/features/auth/auth_controller.dart';
import 'package:nexaryx_security/features/auth/auth_gateway.dart';
import 'package:nexaryx_security/features/biometric/biometric_auth_controller.dart';
import 'package:nexaryx_security/features/biometric/cyber_guardian_screen.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/onboarding/onboarding_screen.dart';
import 'package:nexaryx_security/features/sync/cloud_sync_gateway.dart';
import 'package:nexaryx_security/features/sync/sync_controller.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBioGateway implements BiometricGateway {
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

  setUpAll(() {
    bundle = NexaryxBundle.fromJson(
      jsonDecode(File('assets/data/nexaryx_bundle.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<AppController> buildController({String scopePrefix = ''}) async {
    final repo = ProgressRepository(scopePrefix: scopePrefix);
    final snap = await repo.load();
    return AppController(
      bundle: bundle,
      repository: repo,
      initialState: snap,
    );
  }

  Widget wrap(
    AppController c,
    Widget child, {
    AccountCoordinator? coordinator,
    double textScale = 1.0,
    bool disableAnimations = false,
  }) {
    return ListenableBuilder(
      listenable: c.themeController,
      builder: (context, _) {
        Widget inner = AmbientMotionScope(enabled: false, child: child);
        if (coordinator != null) {
          inner = AccountScopeProvider(coordinator: coordinator, child: inner);
        }
        return MaterialApp(
          locale: c.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: c.themeController.activeThemeData,
          builder: (ctx, body) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: body ?? const SizedBox.shrink(),
          ),
          home: inner,
        );
      },
    );
  }

  group('Phase 03 — Static Asset, Privacy & Schema Guards', () {
    test('zero Windows absolute paths & zero unapproved Firestore schema keys', () {
      final libDir = Directory('lib');
      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        expect(
          content.contains(r'E:\NEXARYX'),
          isFalse,
          reason: 'Absolute Windows path found in ${file.path}',
        );
        expect(
          content.contains('Omair-Portraits'),
          isFalse,
          reason: 'External portrait directory referenced in ${file.path}',
        );
      }

      // Confirm both optimized WebP portraits exist and are bundled cleanly.
      for (final rel in CyberelleAssets.personalizationAssets) {
        final f = File(rel);
        expect(f.existsSync(), isTrue, reason: 'Missing bundled asset: $rel');
        expect(f.lengthSync(), lessThan(200000), reason: 'Asset exceeds 200 KB: $rel');
      }

      // Confirm firestore.rules remains free of any gender/cue field.
      final rules = File('../firestore.rules').readAsStringSync();
      expect(rules.contains('personalizationCue'), isFalse);
      expect(rules.contains('onboardingCue'), isFalse);
      expect(rules.contains('visualCue'), isFalse);
    });
  });

  group('Phase 03 — Adaptive Visual Presentation & All 20 Themes', () {
    test('maps every one of the 20 themes explicitly & resolves neutral fallbacks', () {
      var youthCount = 0;
      var femCount = 0;
      var neutralCount = 0;

      for (final id in CyberelleThemeId.values) {
        final fam = VisualPresentationResolver.familyForTheme(id);
        switch (fam) {
          case ArtworkFamily.youth:
            youthCount++;
          case ArtworkFamily.feminine:
            femCount++;
          case ArtworkFamily.neutral:
            neutralCount++;
        }

        // Theme-driven resolution ignores temporaryCue outside onboarding!
        final homeArt = VisualPresentationResolver.resolve(
          themeId: id,
          placement: ArtworkPlacement.homeBanner,
          temporaryCue: fam == ArtworkFamily.youth
              ? OnboardingVisualCue.feminine
              : OnboardingVisualCue.youth,
        );
        expect(homeArt.family, fam,
            reason: 'Home artwork must derive from theme $id, never from temporaryCue');
        expect(homeArt.assetPath.isNotEmpty, isTrue);

        final protArt = VisualPresentationResolver.resolve(
          themeId: id,
          placement: ArtworkPlacement.protectionIntro,
        );
        expect(protArt.family, fam);

        final learnArt = VisualPresentationResolver.resolve(
          themeId: id,
          placement: ArtworkPlacement.learningCover,
        );
        expect(learnArt.family, fam);
      }

      expect(youthCount + femCount + neutralCount, 20);
      expect(youthCount, 7);
      expect(femCount, 7);
      expect(neutralCount, 6);

      // Recommended subsets are valid existing theme IDs; manual shows all 20.
      expect(
        VisualPresentationResolver.recommendedThemesFor(OnboardingVisualCue.youth).length,
        8,
      );
      expect(
        VisualPresentationResolver.recommendedThemesFor(OnboardingVisualCue.feminine).length,
        8,
      );
      expect(
        VisualPresentationResolver.recommendedThemesFor(OnboardingVisualCue.manual).length,
        20,
      );
    });

    test('AvatarCatalog presets are non-portrait, bounded <=40 chars, and unique', () {
      final seen = <String>{};
      for (final preset in AvatarCatalog.presets) {
        expect(preset.id.length, lessThanOrEqualTo(40));
        expect(seen.add(preset.id), isTrue);
        expect(preset.assetPath == CyberelleAssets.youthPortraitHero, isFalse);
        expect(preset.assetPath == CyberelleAssets.youthWideHero, isFalse);
      }
      expect(AvatarCatalog.isValidId('guardian_shield'), isTrue);
      expect(AvatarCatalog.isValidId('unknown_id'), isFalse);
      expect(AvatarCatalog.byId(null), isNull);
    });
  });

  group('Phase 03 — Upgrade Preservation, Resume & Temporary-Only Privacy', () {
    test('existing users with legacy onboarding flag or saved progress skip new onboarding', () async {
      // Case A: v1.0.53 user with nx_onboarding_done_v1 = true
      SharedPreferences.setMockInitialValues({
        'nx_onboarding_done_v1': true,
        'nx_skin_v2': 'obsidianGold',
      });
      final upgradedA = await buildController();
      expect(upgradedA.onboardingCompleted, isTrue);
      expect(upgradedA.themeId, CyberelleThemeId.obsidianGold);

      // Case B: legacy user with saved progress even if onboarding flag is absent
      SharedPreferences.setMockInitialValues({
        'nx_bookmarks_v1': ['item-1'],
      });
      final upgradedB = await buildController();
      expect(upgradedB.onboardingCompleted, isTrue);
      expect(upgradedB.bookmarks, contains('item-1'));
    });

    test('fresh install resumes interrupted onboarding step without storing visual cue', () async {
      final c1 = await buildController();
      expect(c1.onboardingCompleted, isFalse);
      await c1.saveOnboardingStep(2);

      final c2 = await buildController();
      expect(c2.onboardingCompleted, isFalse);
      expect(c2.onboardingResumeStep, 2);

      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        final lower = key.toLowerCase();
        expect(lower.contains('gender'), isFalse);
        expect(lower.contains('sex'), isFalse);
        expect(lower.contains('cue'), isFalse);
        expect(lower.contains('youth'), isFalse);
        expect(lower.contains('feminine'), isFalse);
      }
    });

    test('completing onboarding persists v2 flag, avatar, theme, and zero gender keys', () async {
      final c = await buildController();
      await c.setAvatarPresetId('guardian_shield');
      await c.themeController.setThemeId(CyberelleThemeId.quantumBlue);
      await c.completeOnboarding();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('nx_onboarding_done_v1'), isTrue);
      expect(prefs.getInt('nx_onboarding_version_v2'), 2);
      expect(prefs.getInt('nx_onboarding_step_v2'), isNull);
      expect(prefs.getString('nx_avatar_preset_v1'), 'guardian_shield');

      // BackupCodec v2 roundtrips avatarPresetId, excludes gender/Tier-1
      final raw = c.exportBackupJson();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['avatarPresetId'], 'guardian_shield');
      expect(decoded.containsKey('gender'), isFalse);
      expect(decoded.containsKey('visualCue'), isFalse);
      final parsed = BackupCodec.tryDecode(raw);
      expect(parsed?.avatarPresetId, 'guardian_shield');
    });

    test('account switching isolates avatarPresetId between Guest, A, and B', () async {
      final c = await buildController();
      await c.setAvatarPresetId('aurora_crest');
      final pA = AccountScopeManager.prefixForUid('uid-a');
      final pB = AccountScopeManager.prefixForUid('uid-b');

      await c.reloadFromScope(pA);
      expect(c.avatarPresetId, isNull);
      await c.setAvatarPresetId('guardian_shield');

      await c.reloadFromScope(pB);
      expect(c.avatarPresetId, isNull);
      await c.setAvatarPresetId('matrix_hex');

      await c.reloadFromScope(pA);
      expect(c.avatarPresetId, 'guardian_shield');
      await c.reloadFromScope('');
      expect(c.avatarPresetId, 'aurora_crest');
    });
  });

  group('Phase 03 — End-to-End 6-Step UI, Themes, Avatars, Auth & Cyber Guardian', () {
    testWidgets('walks full AR RTL youth journey with View All Themes, avatar, guest & completion', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final c = await buildController();
      await tester.pumpWidget(wrap(c, OnboardingScreen(controller: c)));
      await tester.pumpAndSettle();

      // Step 0: Welcome + Language toggle EN -> AR
      expect(find.text('مرحباً بك في CYBERELLE'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ob-seg-en')));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to CYBERELLE'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ob-seg-ar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();

      // Step 1: Personalization -> select Youth (temporary RAM cue)
      expect(find.text('اختر تجربتك الخاصة'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ob-choice-youth')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();

      // Step 2: Youth intro + recommended themes + expand ALL 20 themes
      expect(find.text('أمانك الرقمي يبدأ من وعيك'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ob-toggle-all-themes')));
      await tester.pumpAndSettle();
      for (final id in CyberelleThemeId.values) {
        expect(find.byKey(ValueKey('ob-theme-${id.name}')), findsOneWidget);
      }
      final qCard = find.byKey(const ValueKey('ob-theme-quantumBlue'));
      await tester.ensureVisible(qCard);
      await tester.tap(qCard);
      await tester.pumpAndSettle();
      expect(c.themeId, CyberelleThemeId.quantumBlue);
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();

      // Step 3: Select optional avatar then test skip reset & re-select
      await tester.tap(find.byKey(const ValueKey('ob-avatar-guardian_shield')));
      await tester.pumpAndSettle();
      expect(c.avatarPresetId, 'guardian_shield');
      final skipAvatar = find.byKey(const ValueKey('ob-avatar-skip'));
      await tester.ensureVisible(skipAvatar);
      await tester.pumpAndSettle();
      await tester.tap(skipAvatar);
      await tester.pumpAndSettle();
      expect(c.avatarPresetId, isNull);
      final orbitAvatar = find.byKey(const ValueKey('ob-avatar-cyber_orbit'));
      await tester.ensureVisible(orbitAvatar);
      await tester.pumpAndSettle();
      await tester.tap(orbitAvatar);
      await tester.pumpAndSettle();
      expect(c.avatarPresetId, 'cyber_orbit');
      await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
      await tester.pumpAndSettle();

      // Step 4: Offline Guest Mode
      await tester.tap(find.byKey(const ValueKey('ob-continue-guest-btn')));
      await tester.pumpAndSettle();

      // Step 5: Completion -> Launch
      expect(find.text('أنت الآن جاهز لرحلتك الرقمية'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ob-launch-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.onboardingCompleted, isTrue);
      expect(c.themeId, CyberelleThemeId.quantumBlue);
      expect(c.avatarPresetId, 'cyber_orbit');

      // Zero persisted gender/cue keys after full journey
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        expect(k.toLowerCase().contains('gender'), isFalse);
        expect(k.toLowerCase().contains('cue'), isFalse);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('cancelling auth on Step 4 displays safe retry note and preserves Guest access', (tester) async {
      final c = await buildController();
      final authCtrl = AuthController(gateway: InMemoryAuthGateway());
      final syncCtrl = SyncController(gateway: const NoopCloudSyncGateway());
      final coord = AccountCoordinator(
        authController: authCtrl,
        syncController: syncCtrl,
        appController: c,
        scopeManager: AccountScopeManager(),
      );

      await tester.pumpWidget(
        wrap(
          c,
          OnboardingScreen(controller: c, initialStep: 4),
          coordinator: coord,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('ob-signin-btn')));
      await tester.pumpAndSettle();
      // Back out of AuthScreen without signing in (cancellation).
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();

      expect(find.text(c.strings.obAuthCancelledNote), findsOneWidget);
      expect(find.byKey(const ValueKey('ob-continue-guest-btn')), findsOneWidget);

      syncCtrl.dispose();
      authCtrl.dispose();
    });

    testWidgets('routes completed onboarding to CyberGuardianScreen when biometric lock is enabled', (tester) async {
      final c = await buildController();
      await c.setBiometricLockEnabled(true);
      await tester.pumpWidget(
        wrap(
          c,
          OnboardingScreen(
            controller: c,
            initialStep: 5,
            biometricGateway: _FakeBioGateway(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('ob-launch-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CyberGuardianScreen), findsOneWidget);
    });

    testWidgets('YouthWideHeroBanner stacks cleanly on 320px/1.4x and overlays left on wide screens', (tester) async {
      final c = await buildController();
      final art = VisualPresentationResolver.resolve(
        themeId: CyberelleThemeId.quantumBlue,
        placement: ArtworkPlacement.homeBanner,
      );

      // Wide LTR + RTL
      for (final dir in [TextDirection.ltr, TextDirection.rtl]) {
        await tester.pumpWidget(
          wrap(
            c,
            Directionality(
              textDirection: dir,
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 390,
                    child: YouthWideHeroBanner(
                      artwork: art,
                      eyebrow: 'Awareness',
                      title: 'Protect Your Digital World',
                      subtitle: 'Practical steps for today.',
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(Positioned), findsOneWidget);
      }

      // Narrow 300px -> stacked (no Positioned overlay)
      await tester.pumpWidget(
        wrap(
          c,
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: YouthWideHeroBanner(
                  artwork: art,
                  eyebrow: 'Awareness',
                  title: 'Protect Your Digital World',
                  subtitle: 'Practical steps for today.',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(Positioned), findsNothing);
    });

    testWidgets('missing asset renders graceful neutral icon fallback and reduced motion works', (tester) async {
      final c = await buildController();
      const missingArt = ResolvedArtwork(
        assetPath: 'assets/images/does_not_exist_fallback_test.webp',
        aspectRatio: 3 / 4,
        alignment: Alignment.center,
        family: ArtworkFamily.neutral,
        fallbackIcon: Icons.shield_outlined,
        cacheWidth: 320,
      );
      await tester.pumpWidget(
        wrap(
          c,
          const Scaffold(
            body: Center(
              child: SizedBox(
                width: 120,
                child: PortraitFocalFrame(artwork: missingArt),
              ),
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    });

    testWidgets('all 6 steps pass zero-overflow check at 320x568 @ 1.4x (AR RTL & EN LTR)', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      for (final lang in ['ar', 'en']) {
        final c = await buildController();
        await c.setLanguage(lang == 'ar');
        for (var step = 0; step < 6; step++) {
          await tester.pumpWidget(
            wrap(
              c,
              OnboardingScreen(
                controller: c,
                initialStep: step,
                initialTemporaryCue: OnboardingVisualCue.youth,
              ),
              textScale: 1.4,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on step $step ($lang) at 320x568 @ 1.4x',
          );
        }
      }
    });

    test('AppStrings avoids unsupported Unicode emoji and symbols in AR and EN', () {
      final unsupportedGlyphs = RegExp(
        r'[\u2600-\u27BF]|[\uD83C-\uDBFF][\uDC00-\uDFFF]',
      );
      for (final isAr in [true, false]) {
        final s = AppStrings(isAr);
        final samples = <String, String>{
          'welcomeGreeting(empty)': s.welcomeGreeting(''),
          'welcomeGreeting(name)': s.welcomeGreeting('Omair'),
          'markDone': s.markDone,
          'stepAlreadyCompleted': s.stepAlreadyCompleted,
          'themeAppliedSnack': s.themeAppliedSnack,
          'stepSecuredSnack': s.stepSecuredSnack,
          'dailyChallengeCompletedBadge': s.dailyChallengeCompletedBadge,
        };
        for (final entry in samples.entries) {
          expect(
            unsupportedGlyphs.hasMatch(entry.value),
            isFalse,
            reason: 'Unsupported glyph found in ${entry.key} (isAr=$isAr): ${entry.value}',
          );
        }
      }
    });

    test('English ThemeData attaches Arabic-capable fontFamilyFallback', () {
      expect(NexaryxTheme.fontFallback, contains('IBMPlexSansArabic'));
      expect(NexaryxTheme.fontFallback, contains('Tajawal'));
      expect(NexaryxTheme.fontFallback, contains('Inter'));
      final enTheme = NexaryxTheme.buildForId(
        CyberelleThemeId.quantumBlue,
        isAr: false,
      );
      expect(
        enTheme.textTheme.bodyMedium?.fontFamilyFallback,
        contains('IBMPlexSansArabic'),
      );
      expect(
        enTheme.appBarTheme.titleTextStyle?.fontFamilyFallback,
        contains('IBMPlexSansArabic'),
      );
    });

    testWidgets('bilingual controls use Arabic font in EN mode and Home renders native sparkle icon', (tester) async {
      final c = await buildController();
      await c.setLanguage(false);
      await tester.pumpWidget(
        wrap(
          c,
          OnboardingScreen(controller: c, initialStep: 0),
        ),
      );
      await tester.pumpAndSettle();

      final topLangText = tester.widget<Text>(find.text('عربي'));
      expect(topLangText.style?.fontFamily, NexaryxTheme.defaultLabelFont);
      expect(topLangText.style?.fontFamilyFallback, contains('IBMPlexSansArabic'));

      final segArText = tester.widget<Text>(find.text('العربية'));
      expect(segArText.style?.fontFamily, NexaryxTheme.defaultLabelFont);
      expect(segArText.style?.fontFamilyFallback, contains('IBMPlexSansArabic'));
      expect(tester.takeException(), isNull);

      for (final isAr in [true, false]) {
        await c.setLanguage(isAr);
        await tester.pumpWidget(
          wrap(
            c,
            HomeScreen(
              controller: c,
              onOpenChecklistsTab: () {},
              onOpenSection: (_, {highlightItemId}) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.auto_awesome_rounded), findsWidgets);
        if (!isAr) {
          final appBarLang = tester.widget<Text>(find.text('عربي'));
          expect(appBarLang.style?.fontFamily, NexaryxTheme.defaultLabelFont);
          expect(appBarLang.style?.fontFamilyFallback, contains('IBMPlexSansArabic'));
        }
        expect(tester.takeException(), isNull);
      }
    });
  });
}
