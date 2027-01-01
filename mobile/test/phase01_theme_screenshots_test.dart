import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/theme_controller.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_chat_screen.dart';
import 'package:nexaryx_security/features/basirah/basirah_controller.dart';
import 'package:nexaryx_security/features/basirah/basirah_secret_store.dart';
import 'package:nexaryx_security/features/biometric/biometric_auth_controller.dart';
import 'package:nexaryx_security/features/biometric/cyber_guardian_screen.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/learning/learning_hub_screen.dart';
import 'package:nexaryx_security/features/protection/protection_center_screen.dart';
import 'package:nexaryx_security/features/protection/protection_controller.dart';
import 'package:nexaryx_security/features/protection/protection_repository.dart';
import 'package:nexaryx_security/features/protection/protection_secret_store.dart';
import 'package:nexaryx_security/features/settings/settings_screen.dart';
import 'package:nexaryx_security/features/settings/theme_studio_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _captureEnabled = bool.fromEnvironment('CAPTURE_THEME_SCREENSHOTS');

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

Future<void> _loadMaterialIcons() async {
  final candidates = <String>[];
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    candidates.add('$envRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  }
  try {
    final exe = File(Platform.resolvedExecutable);
    // Typical path: <flutter>/bin/cache/dart-sdk/bin/dart
    final flutterRoot = exe.parent.parent.parent.parent.parent.path;
    candidates.add('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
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
  String outPath,
) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 200));
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
  final byteData =
      await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
  final bytes = byteData!.buffer.asUint8List();
  await tester.runAsync(() async {
    final file = File(outPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  });
  image?.dispose();
}

void main() {
  if (!_captureEnabled) {
    test('screenshot capture skipped unless CAPTURE_THEME_SCREENSHOTS=true', () {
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

    // Load real bundled offline fonts so screenshots reflect production typography.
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

    // Load MaterialIcons from the active Flutter SDK so icons render crisply.
    await _loadMaterialIcons();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<void> pumpAndSnap(
    WidgetTester tester, {
    required CyberelleThemeId themeId,
    required bool isAr,
    required Widget child,
    required String filename,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    final key = GlobalKey();
    final tc = ThemeController(initialThemeId: themeId, initialIsAr: isAr);

    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(isAr ? 'ar' : 'en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: tc.activeThemeData,
          builder: (_, inner) => AmbientMotionScope(
            enabled: false,
            child: inner ?? const SizedBox.shrink(),
          ),
          home: child,
        ),
      ),
    );
    await _capture(tester, key, 'build/theme-screenshots/$filename');
    tc.dispose();
  }

  testWidgets('capture all 5 theme collections and representative Light/Dark screens', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = ProgressRepository();
    final baseState = await repo.load();

    // 1. Capture all 5 collections inside ThemeStudioScreen
    final collectionCases = [
      (ThemeCollection.originals, CyberelleThemeId.instaLight, 'collection_01_originals.png'),
      (ThemeCollection.seasonal, CyberelleThemeId.springBlossom, 'collection_02_seasonal.png'),
      (ThemeCollection.natureAtmosphere, CyberelleThemeId.emeraldForest, 'collection_03_nature.png'),
      (ThemeCollection.culturalOccasion, CyberelleThemeId.ramadanSerenity, 'collection_04_cultural.png'),
      (ThemeCollection.cyberEdition, CyberelleThemeId.neonCyberpunk, 'collection_05_cyber.png'),
    ];

    for (final (col, activeId, file) in collectionCases) {
      final tc = ThemeController(initialThemeId: activeId, initialIsAr: true);
      final appCtrl = AppController(
        bundle: bundle,
        stories: stories,
        repository: repo,
        initialState: baseState,
        themeController: tc,
      );
      await appCtrl.completeOnboarding();
      await pumpAndSnap(
        tester,
        themeId: activeId,
        isAr: true,
        filename: file,
        child: ThemeStudioScreen(
          controller: appCtrl,
          initialCollection: col,
          initialPreviewThemeId: activeId,
        ),
      );
      appCtrl.dispose();
    }

    // 2. Representative Light & Dark comparisons across main application screens
    Future<void> captureMainScreens(CyberelleThemeId id, String prefix, bool isAr) async {
      final tc = ThemeController(initialThemeId: id, initialIsAr: isAr);
      final appCtrl = AppController(
        bundle: bundle,
        stories: stories,
        repository: repo,
        initialState: baseState,
        themeController: tc,
      );
      await appCtrl.completeOnboarding();
      await appCtrl.setDisplayName(isAr ? 'ملاك' : 'Malak');
      final bc = BasirahController(
        appController: appCtrl,
        secretStore: InMemoryBasirahSecretStore(),
      );
      await bc.init();
      final pc = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
      );
      await pc.init();

      await pumpAndSnap(
        tester,
        themeId: id,
        isAr: isAr,
        filename: '${prefix}_home.png',
        child: HomeScreen(
          controller: appCtrl,
          basirahController: bc,
          onOpenChecklistsTab: () {},
          onOpenSection: (_, {highlightItemId}) {},
          onOpenLesson: (_, __) {},
          onOpenArticle: (_) {},
          onOpenStoriesTab: () {},
          onOpenProfileTab: () {},
          onOpenBasirahChat: () {},
          onOpenBasirahSettings: () {},
        ),
      );

      await pumpAndSnap(
        tester,
        themeId: id,
        isAr: isAr,
        filename: '${prefix}_learning.png',
        child: LearningHubScreen(
          controller: appCtrl,
          subTabController: ValueNotifier<int>(0),
          onOpenSection: (_, {highlightItemId}) {},
          onOpenLesson: (_, __) {},
          onOpenArticle: (_) {},
          onOpenStory: (_) {},
        ),
      );

      await pumpAndSnap(
        tester,
        themeId: id,
        isAr: isAr,
        filename: '${prefix}_protection.png',
        child: ProtectionCenterScreen(
          controller: appCtrl,
          protectionController: pc,
          onOpenSection: (_, {highlightItemId}) {},
          onOpenLearningSubTab: (_) {},
          onOpenBasirahTab: () {},
          onOpenProfileTab: () {},
        ),
      );

      await pumpAndSnap(
        tester,
        themeId: id,
        isAr: isAr,
        filename: '${prefix}_basirah.png',
        child: BasirahChatScreen(basirahController: bc),
      );

      await pumpAndSnap(
        tester,
        themeId: id,
        isAr: isAr,
        filename: '${prefix}_cyber_guardian.png',
        child: CyberGuardianScreen(
          controller: appCtrl,
          gateway: _FakeBioGateway(),
          autoPrompt: false,
        ),
      );

      await pumpAndSnap(
        tester,
        themeId: id,
        isAr: isAr,
        filename: '${prefix}_settings.png',
        child: SettingsScreen(
          controller: appCtrl,
          onOpenSection: (_, {highlightItemId}) {},
          onOpenArticle: (_) {},
        ),
      );

      bc.dispose();
      appCtrl.dispose();
    }

    await captureMainScreens(CyberelleThemeId.yemeniHeritage, 'light_yemeni', true);
    await captureMainScreens(CyberelleThemeId.ramadanSerenity, 'dark_ramadan', true);
    await captureMainScreens(CyberelleThemeId.pearlPlatinum, 'light_platinum_en', false);
    await captureMainScreens(CyberelleThemeId.obsidianGold, 'dark_obsidian_en', false);
  });
}
