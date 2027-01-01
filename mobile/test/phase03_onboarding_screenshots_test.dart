import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/assets/cyberelle_assets.dart';
import 'package:nexaryx_security/core/presentation/visual_presentation_models.dart';
import 'package:nexaryx_security/core/presentation/visual_presentation_resolver.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/account/account_coordinator.dart';
import 'package:nexaryx_security/features/account/account_scope_manager.dart';
import 'package:nexaryx_security/features/auth/auth_controller.dart';
import 'package:nexaryx_security/features/auth/auth_gateway.dart';
import 'package:nexaryx_security/features/auth/auth_screen.dart';
import 'package:nexaryx_security/features/gamification/gamification_controller.dart';
import 'package:nexaryx_security/features/gamification/learning_journey_view.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/onboarding/onboarding_screen.dart';
import 'package:nexaryx_security/features/protection/protection_center_screen.dart';
import 'package:nexaryx_security/features/protection/protection_controller.dart';
import 'package:nexaryx_security/features/protection/protection_repository.dart';
import 'package:nexaryx_security/features/protection/protection_secret_store.dart';
import 'package:nexaryx_security/features/splash/splash_screen.dart';
import 'package:nexaryx_security/features/sync/cloud_sync_gateway.dart';
import 'package:nexaryx_security/features/sync/sync_controller.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _captureEnabled = bool.fromEnvironment('CAPTURE_PHASE03_SCREENSHOTS');
const _outDir = 'build/phase03-screenshots';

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

Future<void> _precacheAll(WidgetTester tester, BuildContext context) async {
  const assets = [
    CyberelleAssets.youthPortraitHero,
    CyberelleAssets.youthWideHero,
    CyberelleAssets.splashMobile,
    CyberelleAssets.mascotPortrait,
    CyberelleAssets.onboardingPrivacy,
    CyberelleAssets.onboardingEmpowerment,
    CyberelleAssets.learningFundamentals,
    CyberelleAssets.protectionSmartphoneProtection,
    CyberelleAssets.protectionIncidentResponse,
    CyberelleAssets.emptyNoLearningProgress,
    CyberelleAssets.achievementLearningMilestone,
    VisualPresentationResolver.commonHeroWideAsset,
    VisualPresentationResolver.commonIconPortraitAsset,
  ];
  await tester.runAsync(() async {
    for (final path in assets) {
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {}
    }
  });
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String filename,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 220));
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
  final byteData =
      await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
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
    test('Phase 03 screenshot capture skipped unless CAPTURE_PHASE03_SCREENSHOTS=true', () {
      expect(true, isTrue);
    });
    return;
  }

  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    bundle = NexaryxBundle.fromJson(
      jsonDecode(File('assets/data/nexaryx_bundle.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    stories = StoriesCatalog.fromJson(
      jsonDecode(File('assets/data/cybersecurity_stories.json').readAsStringSync())
          as Map<String, dynamic>,
    ).stories;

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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<void> snap(
    WidgetTester tester, {
    required String filename,
    required CyberelleThemeId themeId,
    required Widget child,
    required AppController controller,
    bool isAr = true,
    Size size = const Size(390, 844),
    double textScale = 1.0,
    AccountCoordinator? coordinator,
    Future<void> Function(WidgetTester tester)? afterPump,
  }) async {
    tester.view.physicalSize = Size(size.width * 2, size.height * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await controller.setLanguage(isAr ? 'ar' : 'en');
    await controller.themeController.setThemeId(themeId);

    final boundaryKey = GlobalKey();
    Widget body = AmbientMotionScope(enabled: false, child: child);
    if (coordinator != null) {
      body = AccountScopeProvider(coordinator: coordinator, child: body);
    }

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(isAr ? 'ar' : 'en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: controller.themeController.activeThemeData,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              devicePixelRatio: 2.0,
              textScaler: TextScaler.linear(textScale),
              disableAnimations: true,
            ),
            child: body,
          ),
        ),
      ),
    );
    await _precacheAll(tester, boundaryKey.currentContext!);
    if (afterPump != null) {
      await afterPump(tester);
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 120));
    await _capture(tester, boundaryKey, filename);
  }

  testWidgets('capture all 22 Phase 03 real rendered screenshots', (tester) async {
    final repo = ProgressRepository();
    final c = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
      stories: stories,
    );
    final authCtrl = AuthController(gateway: InMemoryAuthGateway());
    final syncCtrl = SyncController(gateway: const NoopCloudSyncGateway());
    final coord = AccountCoordinator(
      authController: authCtrl,
      syncController: syncCtrl,
      appController: c,
      scopeManager: AccountScopeManager(),
    );
    final gc = GamificationController(appController: c);
    await gc.init();
    final pc = ProtectionController(
      appController: c,
      repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
    );
    await pc.init();

    // 1. Common Splash
    await snap(
      tester,
      filename: '01_splash_common_ar.png',
      themeId: CyberelleThemeId.instaDark,
      controller: c,
      child: SplashScreen(controller: c),
    );

    // 2–3. Welcome + Language (AR & EN)
    await snap(
      tester,
      filename: '02_welcome_lang_ar.png',
      themeId: CyberelleThemeId.instaLight,
      controller: c,
      child: OnboardingScreen(controller: c, initialStep: 0),
    );
    await snap(
      tester,
      filename: '03_welcome_lang_en.png',
      themeId: CyberelleThemeId.instaLight,
      controller: c,
      isAr: false,
      child: OnboardingScreen(controller: c, initialStep: 0),
    );

    // 4–5. Personalization (AR & EN)
    await snap(
      tester,
      filename: '04_personalization_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      child: OnboardingScreen(
        controller: c,
        initialStep: 1,
        initialTemporaryCue: OnboardingVisualCue.youth,
      ),
    );
    await snap(
      tester,
      filename: '05_personalization_en.png',
      themeId: CyberelleThemeId.auroraViolet,
      controller: c,
      isAr: false,
      child: OnboardingScreen(
        controller: c,
        initialStep: 1,
        initialTemporaryCue: OnboardingVisualCue.feminine,
      ),
    );

    // 6–8. Intro + Theme Recommendations & All 20
    await snap(
      tester,
      filename: '06_youth_intro_themes_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      child: OnboardingScreen(
        controller: c,
        initialStep: 2,
        initialTemporaryCue: OnboardingVisualCue.youth,
      ),
    );
    await snap(
      tester,
      filename: '07_feminine_intro_themes_ar.png',
      themeId: CyberelleThemeId.auroraViolet,
      controller: c,
      child: OnboardingScreen(
        controller: c,
        initialStep: 2,
        initialTemporaryCue: OnboardingVisualCue.feminine,
      ),
    );
    await snap(
      tester,
      filename: '08_manual_all_themes_ar.png',
      themeId: CyberelleThemeId.instaLight,
      controller: c,
      child: OnboardingScreen(
        controller: c,
        initialStep: 2,
        initialTemporaryCue: OnboardingVisualCue.manual,
      ),
    );

    // 9. Avatar Selection
    await c.setAvatarPresetId('guardian_shield');
    await snap(
      tester,
      filename: '09_avatar_selection_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      child: OnboardingScreen(controller: c, initialStep: 3),
    );

    // 10–11. Account / Guest Privacy & Auth Form
    await snap(
      tester,
      filename: '10_account_guest_privacy_ar.png',
      themeId: CyberelleThemeId.instaDark,
      controller: c,
      coordinator: coord,
      child: OnboardingScreen(controller: c, initialStep: 4),
    );
    await snap(
      tester,
      filename: '11_auth_form_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      child: AuthScreen(
        authController: authCtrl,
        strings: c.strings,
        isAr: true,
      ),
    );

    // 12–13. Completion (Youth & Feminine)
    await snap(
      tester,
      filename: '12_completion_youth_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      coordinator: coord,
      child: OnboardingScreen(
        controller: c,
        initialStep: 5,
        initialTemporaryCue: OnboardingVisualCue.youth,
      ),
    );
    await snap(
      tester,
      filename: '13_completion_feminine_ar.png',
      themeId: CyberelleThemeId.auroraViolet,
      controller: c,
      coordinator: coord,
      child: OnboardingScreen(
        controller: c,
        initialStep: 5,
        initialTemporaryCue: OnboardingVisualCue.feminine,
      ),
    );

    // 14–17. Home (Youth AR, Youth EN, Feminine AR, Neutral AR)
    await c.completeOnboarding();
    await snap(
      tester,
      filename: '14_home_youth_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      child: HomeScreen(
        controller: c,
        gamificationController: gc,
        protectionController: pc,
        onOpenChecklistsTab: () {},
        onOpenSection: (_, {highlightItemId}) {},
      ),
    );
    await snap(
      tester,
      filename: '15_home_youth_en.png',
      themeId: CyberelleThemeId.obsidianGold,
      controller: c,
      isAr: false,
      child: HomeScreen(
        controller: c,
        gamificationController: gc,
        protectionController: pc,
        onOpenChecklistsTab: () {},
        onOpenSection: (_, {highlightItemId}) {},
      ),
    );
    await snap(
      tester,
      filename: '16_home_feminine_ar.png',
      themeId: CyberelleThemeId.instaLight,
      controller: c,
      child: HomeScreen(
        controller: c,
        gamificationController: gc,
        protectionController: pc,
        onOpenChecklistsTab: () {},
        onOpenSection: (_, {highlightItemId}) {},
      ),
    );
    await snap(
      tester,
      filename: '17_home_neutral_ar.png',
      themeId: CyberelleThemeId.emeraldForest,
      controller: c,
      child: HomeScreen(
        controller: c,
        gamificationController: gc,
        protectionController: pc,
        onOpenChecklistsTab: () {},
        onOpenSection: (_, {highlightItemId}) {},
      ),
    );

    // 18–19. Protection (Youth & Feminine)
    await snap(
      tester,
      filename: '18_protection_youth_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      child: ProtectionCenterScreen(
        controller: c,
        protectionController: pc,
        onOpenSection: (_, {highlightItemId}) {},
        onOpenLearningSubTab: (_) {},
        onOpenBasirahTab: () {},
        onOpenProfileTab: () {},
      ),
    );
    await snap(
      tester,
      filename: '19_protection_feminine_ar.png',
      themeId: CyberelleThemeId.instaLight,
      controller: c,
      child: ProtectionCenterScreen(
        controller: c,
        protectionController: pc,
        onOpenSection: (_, {highlightItemId}) {},
        onOpenLearningSubTab: (_) {},
        onOpenBasirahTab: () {},
        onOpenProfileTab: () {},
      ),
    );

    // 20. Learning Journey (Youth)
    await snap(
      tester,
      filename: '20_learning_youth_ar.png',
      themeId: CyberelleThemeId.cyberMatrix,
      controller: c,
      child: Scaffold(
        appBar: AppBar(title: Text(c.strings.tabLearning)),
        body: LearningJourneyView(
          appController: c,
          gamificationController: gc,
          onOpenLesson: (_, __) {},
          onOpenDailyChallenge: () {},
        ),
      ),
    );

    // 21–22. Compact 320x568 @ 1.3x viewport checks
    await snap(
      tester,
      filename: '21_compact_320_personalization_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      size: const Size(320, 568),
      textScale: 1.3,
      child: OnboardingScreen(
        controller: c,
        initialStep: 1,
        initialTemporaryCue: OnboardingVisualCue.youth,
      ),
    );
    await snap(
      tester,
      filename: '22_compact_320_home_youth_ar.png',
      themeId: CyberelleThemeId.quantumBlue,
      controller: c,
      size: const Size(320, 568),
      textScale: 1.3,
      child: HomeScreen(
        controller: c,
        gamificationController: gc,
        protectionController: pc,
        onOpenChecklistsTab: () {},
        onOpenSection: (_, {highlightItemId}) {},
      ),
    );

    pc.dispose();
    gc.dispose();
    syncCtrl.dispose();
    authCtrl.dispose();
  });
}
