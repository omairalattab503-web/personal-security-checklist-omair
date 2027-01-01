import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/assets/cyberelle_assets.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/gamification/achievements_xp_screen.dart';
import 'package:nexaryx_security/features/gamification/daily_challenge_screen.dart';
import 'package:nexaryx_security/features/gamification/gamification_controller.dart';
import 'package:nexaryx_security/features/gamification/gamification_models.dart';
import 'package:nexaryx_security/features/gamification/learning_paths_catalog.dart';
import 'package:nexaryx_security/features/onboarding/onboarding_screen.dart';
import 'package:nexaryx_security/features/protection/cyber_sos_catalog.dart';
import 'package:nexaryx_security/features/protection/cyber_sos_screen.dart';
import 'package:nexaryx_security/features/protection/protection_center_screen.dart';
import 'package:nexaryx_security/features/protection/protection_controller.dart';
import 'package:nexaryx_security/features/protection/protection_models.dart';
import 'package:nexaryx_security/features/protection/protection_repository.dart';
import 'package:nexaryx_security/features/protection/protection_secret_store.dart';
import 'package:nexaryx_security/features/protection/security_score_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() {
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final storiesRaw = File('assets/data/cybersecurity_stories.json').readAsStringSync();
    stories = StoriesCatalog.fromJson(jsonDecode(storiesRaw) as Map<String, dynamic>).stories;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapScreen({
    required AppController appCtrl,
    required Widget child,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      locale: appCtrl.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: NexaryxTheme.build(appCtrl.skin, isAr: appCtrl.isAr),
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

  group('CYBERELLE 49 Visual Assets Integrity', () {
    test('all 49 curated production WebP assets exist on disk with valid mappings and zero excluded files', () {
      expect(CyberelleAssets.allCuratedAssets.length, 49);
      final unique = CyberelleAssets.allCuratedAssets.toSet();
      expect(unique.length, 49);

      for (final path in CyberelleAssets.allCuratedAssets) {
        final f = File(path);
        expect(f.existsSync(), isTrue, reason: 'Missing asset: $path');
        expect(path.endsWith('.webp'), isTrue, reason: 'Expected optimized WebP: $path');
        expect(f.lengthSync(), greaterThan(1000), reason: 'Asset suspiciously small: $path');
        expect(path.contains('00-Preview'), isFalse);
        expect(path.contains('cyberelle_master'), isFalse);
      }

      for (final lp in LearningPathsCatalog.all) {
        expect(File(CyberelleAssets.learningPath(lp.id)).existsSync(), isTrue);
      }
      for (final s in stories) {
        expect(s.imageAsset, CyberelleAssets.story(s.id));
        expect(File(s.imageAsset).existsSync(), isTrue);
      }
      for (final id in ProtectionCategoryId.values) {
        expect(File(CyberelleAssets.protectionCategory(id)).existsSync(), isTrue);
      }
      for (final c in CyberSosCatalog.all) {
        expect(File(CyberelleAssets.cyberSos(c.id)).existsSync(), isTrue);
      }
      for (final a in AchievementCatalog.all) {
        expect(File(CyberelleAssets.achievementBadge(a.id)).existsSync(), isTrue);
      }
    });

    test('zero runtime references to external E: drive, excluded files, or deleted directory', () {
      final libFiles = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final f in libFiles) {
        final text = f.readAsStringSync();
        expect(text.contains('E:\\NEXARYX'), isFalse, reason: 'External drive ref in ${f.path}');
        expect(text.contains('00-Preview.webp'), isFalse, reason: 'Contact sheet ref in ${f.path}');
        expect(text.contains('cyberelle_master.png'), isFalse, reason: 'Master PNG ref in ${f.path}');
        expect(text.contains('images/cybersecurity_stories'), isFalse, reason: 'Old stories dir ref in ${f.path}');
      }
      expect(File('pubspec.yaml').readAsStringSync().contains('images/cybersecurity_stories'), isFalse);
      expect(File('assets/data/cybersecurity_stories.json').readAsStringSync().contains('images/cybersecurity_stories'), isFalse);

      // Guard portrait mascot decoding against 1:1 cacheHeight distortion.
      final settingsText = File('lib/features/settings/settings_screen.dart').readAsStringSync();
      final mascotIdx = settingsText.indexOf('CyberelleAssets.mascotPortrait');
      expect(mascotIdx, greaterThan(-1));
      final snippetEnd = (mascotIdx + 360).clamp(0, settingsText.length);
      final mascotSnippet = settingsText.substring(mascotIdx, snippetEnd);
      expect(mascotSnippet.contains('cacheHeight'), isFalse, reason: 'Portrait mascot must use single-axis cacheWidth only');
    });
  });

  group('CYBERELLE Visual Assets — All 4 Themes Responsive (320×568 @ 1.4x)', () {
    for (final skin in NexaryxSkin.values) {
      testWidgets('zero overflow across integrated screens (${skin.name})', (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;

        final isAr = skin != NexaryxSkin.obsidianGold;
        final repo = ProgressRepository();
        final appCtrl = AppController(
          bundle: bundle,
          stories: stories,
          repository: repo,
          initialState: await repo.load(),
        );
        await appCtrl.setLanguage(isAr);
        await appCtrl.setSkin(skin);

        final gc = GamificationController(appController: appCtrl);
        await gc.init();
        final pc = ProtectionController(
          appController: appCtrl,
          repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
        );
        await pc.init();

        final screens = [
          OnboardingScreen(controller: appCtrl),
          ProtectionCenterScreen(
            controller: appCtrl,
            protectionController: pc,
            onOpenSection: (_, {highlightItemId}) {},
            onOpenLearningSubTab: (_) {},
            onOpenBasirahTab: () {},
            onOpenProfileTab: () {},
          ),
          CyberSosScreen(protectionController: pc),
          AchievementsXpScreen(
            appController: appCtrl,
            gamificationController: gc,
          ),
          DailyChallengeScreen(
            appController: appCtrl,
            gamificationController: gc,
          ),
          SecurityScoreScreen(protectionController: pc),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(
            wrapScreen(appCtrl: appCtrl, child: screen, textScale: 1.4),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on ${screen.runtimeType} in ${skin.name}',
          );
        }

        // Verify all 6 personalized onboarding steps render cleanly at 1.4× with zero overflow
        // and preserve 3:4 portrait aspect ratio on the personalization step.
        await tester.pumpWidget(
          wrapScreen(
            appCtrl: appCtrl,
            child: OnboardingScreen(controller: appCtrl),
            textScale: 1.4,
          ),
        );
        await tester.pumpAndSettle();
        for (var step = 0; step < 6; step++) {
          if (step == 1) {
            final arWidgets = tester.widgetList<AspectRatio>(find.byType(AspectRatio));
            expect(arWidgets.any((a) => (a.aspectRatio - 3 / 4).abs() < 0.001), isTrue);
          }
          expect(tester.takeException(), isNull, reason: 'Overflow on onboarding step $step (${skin.name})');
          if (step == 4) {
            await tester.tap(find.byKey(const ValueKey('ob-continue-guest-btn')));
            await tester.pumpAndSettle();
          } else if (step < 5) {
            await tester.tap(find.byKey(const ValueKey('ob-next-btn')));
            await tester.pumpAndSettle();
          }
        }

        gc.dispose();
        pc.dispose();
      });
    }
  });
}
