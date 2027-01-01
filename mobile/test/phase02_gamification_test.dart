import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/gamification/achievements_xp_screen.dart';
import 'package:nexaryx_security/features/gamification/daily_challenge_bank.dart';
import 'package:nexaryx_security/features/gamification/daily_challenge_screen.dart';
import 'package:nexaryx_security/features/gamification/gamification_controller.dart';
import 'package:nexaryx_security/features/gamification/gamification_models.dart';
import 'package:nexaryx_security/features/gamification/learning_journey_view.dart';
import 'package:nexaryx_security/features/gamification/learning_paths_catalog.dart';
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
  });

  Future<AppController> makeAppController({bool isAr = true}) async {
    final repo = ProgressRepository();
    final c = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    await c.setLanguage(isAr);
    return c;
  }

  Widget wrap({
    required Widget child,
    bool isAr = true,
    NexaryxSkin skin = NexaryxSkin.instaLight,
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
      theme: NexaryxTheme.build(skin, isAr: isAr),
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

  group('Phase 2 — Learning Pathways & Data Integrity', () {
    test('all 6 pathways map every real section (12) and all 258 lessons with zero duplicates', () async {
      final appCtrl = await makeAppController();
      final gc = GamificationController(appController: appCtrl);
      await gc.init();

      final progress = gc.learningProgress;
      expect(progress.pathways.length, 6);
      expect(progress.totalLessons, 258);

      final seenSlugs = <String>{};
      final seenIds = <String>{};
      for (final path in LearningPathsCatalog.all) {
        for (final slug in path.sectionSlugs) {
          expect(seenSlugs.add(slug), isTrue, reason: 'Duplicate section slug: $slug');
        }
      }
      expect(seenSlugs.length, 12);

      for (final pp in progress.pathways) {
        for (final lp in pp.lessons) {
          expect(seenIds.add(lp.item.id), isTrue, reason: 'Duplicate lesson ID: ${lp.item.id}');
        }
        // Initially first lesson is `current`, rest are `upcoming`
        expect(pp.lessons.first.status, LessonStatus.current);
        expect(pp.lessons.skip(1).every((l) => l.status == LessonStatus.upcoming), isTrue);
      }
      expect(seenIds.length, 258);
      expect(progress.continueLesson, isNotNull);

      gc.dispose();
    });
  });

  group('Phase 2 — XP Ledger, Levels & Duplicate Prevention', () {
    test('exact level thresholds (0, 100, 300, 600, 1000) resolve properly', () {
      expect(LevelCatalog.resolve(0).current.level, 1);
      expect(LevelCatalog.resolve(99).current.level, 1);
      expect(LevelCatalog.resolve(99).xpRemaining, 1);
      expect(LevelCatalog.resolve(100).current.level, 2);
      expect(LevelCatalog.resolve(299).current.level, 2);
      expect(LevelCatalog.resolve(300).current.level, 3);
      expect(LevelCatalog.resolve(600).current.level, 4);
      expect(LevelCatalog.resolve(1000).current.level, 5);
      expect(LevelCatalog.resolve(1500).current.level, 5);
      expect(LevelCatalog.resolve(1500).next, isNull);
    });

    test('awards XP once per lesson/quiz/daily/pathway and prevents duplicates on repeat & restart', () async {
      var now = DateTime(2027, 1, 1, 10, 0);
      final appCtrl = await makeAppController();
      final gc = GamificationController(
        appController: appCtrl,
        clock: () => now,
      );
      await gc.init();

      // 1. Complete lesson -> +10 XP & First Step badge
      final firstLesson = gc.learningProgress.pathways.first.lessons.first;
      await appCtrl.toggleCompleted(firstLesson.item.id);
      await Future<void>.delayed(Duration.zero);
      expect(gc.totalXp, 10);
      expect(gc.isBadgeUnlocked('first_step'), isTrue);

      // Uncheck & recheck same lesson -> NO duplicate XP!
      await appCtrl.toggleCompleted(firstLesson.item.id);
      await Future<void>.delayed(Duration.zero);
      await appCtrl.toggleCompleted(firstLesson.item.id);
      await Future<void>.delayed(Duration.zero);
      expect(gc.totalXp, 10);

      // 2. Pass quiz -> +20 XP once; retaking same quiz yields false & 0 extra XP
      expect(
        await gc.recordQuizPassed(quizId: 'story:rsa', titleAr: 'قصة RSA', titleEn: 'RSA Story'),
        isTrue,
      );
      expect(gc.totalXp, 30);
      expect(
        await gc.recordQuizPassed(quizId: 'story:rsa', titleAr: 'قصة RSA', titleEn: 'RSA Story'),
        isFalse,
      );
      expect(gc.totalXp, 30);

      // 3. Daily challenge -> +15 XP once per local calendar day
      final day1Challenge = gc.todayChallenge;
      final res1 = await gc.submitDailyChallengeAnswer(day1Challenge.correctIndex);
      expect(res1.isCorrect, isTrue);
      expect(res1.xpAwarded, 15);
      expect(gc.totalXp, 45);
      expect(gc.isBadgeUnlocked('first_challenge'), isTrue);

      // Submitting again same day returns cached result & NO extra XP
      final resDup = await gc.submitDailyChallengeAnswer((day1Challenge.correctIndex + 1) % 2);
      expect(resDup.selectedIndex, day1Challenge.correctIndex);
      expect(gc.totalXp, 45);

      // Complete 6 more daily challenges across distinct days -> Challenge Master badge (7 total)
      for (var d = 2; d <= 7; d++) {
        now = DateTime(2027, 1, d, 10, 0);
        await gc.submitDailyChallengeAnswer(gc.todayChallenge.correctIndex);
      }
      expect(gc.completedDailyChallengesCount, 7);
      expect(gc.isBadgeUnlocked('challenge_master'), isTrue);
      expect(gc.totalXp, 30 + (7 * 15)); // 135 XP -> Level 2!
      expect(gc.userLevel.current.level, 2);

      // 4. Complete full pathway -> 40 lessons * 10 + 50 pathway bonus
      final path1 = gc.learningProgress.pathways.first;
      for (final lp in path1.lessons) {
        await appCtrl.setCompleted(lp.item.id, true);
      }
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(gc.isBadgeUnlocked('curious_learner'), isTrue);
      expect(gc.isBadgeUnlocked('knowledge_seeker'), isTrue);
      expect(gc.isBadgeUnlocked('first_journey'), isTrue);
      final expectedXp = 20 + (7 * 15) + (path1.totalCount * 10) + 50;
      expect(gc.totalXp, expectedXp);

      // 5. Restart persistence check
      final restartedApp = await makeAppController();
      final restartedGc = GamificationController(
        appController: restartedApp,
        clock: () => now,
      );
      await restartedGc.init();
      expect(restartedGc.totalXp, expectedXp);
      expect(restartedGc.userLevel.current.level, LevelCatalog.resolve(expectedXp).current.level);
      expect(restartedGc.completedDailyChallengesCount, 7);
      expect(restartedGc.isBadgeUnlocked('first_journey'), isTrue);
      expect(restartedGc.isBadgeUnlocked('challenge_master'), isTrue);
      expect(restartedGc.transactions.isNotEmpty, isTrue);

      gc.dispose();
      restartedGc.dispose();
    });

    test('DailyChallengeBank returns deterministic challenge per date and rotates across days', () {
      expect(DailyChallengeBank.challenges.length, greaterThanOrEqualTo(12));
      final d1 = DateTime(2027, 1, 1);
      final d1Later = DateTime(2027, 1, 1, 23, 59);
      final d2 = DateTime(2027, 1, 2);
      expect(DailyChallengeBank.challengeForDate(d1).id,
          DailyChallengeBank.challengeForDate(d1Later).id);
      expect(DailyChallengeBank.challengeForDate(d1).id,
          isNot(DailyChallengeBank.challengeForDate(d2).id));
    });
  });

  group('Phase 2 — Theme Compatibility, CYBERELLE Lock & Responsive (320×568 @ 1.4x)', () {
    test('CYBERELLE themes and original tokens remain strictly unmodified', () {
      expect(NexaryxPalette.instaLight.surface, const Color(0xFFFFF9FC));
      expect(NexaryxPalette.instaLight.gold, const Color(0xFFD62976));
      expect(NexaryxPalette.instaDark.surface, const Color(0xFF11091D));
      expect(NexaryxPalette.auroraViolet.surface, const Color(0xFF0B0918));
      expect(NexaryxPalette.obsidianGold.surface, const Color(0xFF09090D));
    });

    for (final skin in NexaryxSkin.values) {
      testWidgets('Zero overflow on Journey, PathwayDetail, DailyChallenge & Achievements (${skin.name})', (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;

        final isAr = skin != NexaryxSkin.obsidianGold;
        final appCtrl = await makeAppController(isAr: isAr);
        final gc = GamificationController(
          appController: appCtrl,
          clock: () => DateTime(2027, 1, 1, 12, 0),
        );
        await gc.init();

        await tester.pumpWidget(
          wrap(
            isAr: isAr,
            skin: skin,
            textScale: 1.4,
            child: Scaffold(
              body: LearningJourneyView(
                appController: appCtrl,
                gamificationController: gc,
                onOpenLesson: (_, __) {},
                onOpenDailyChallenge: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrap(
            isAr: isAr,
            skin: skin,
            textScale: 1.4,
            child: PathwayDetailScreen(
              appController: appCtrl,
              gamificationController: gc,
              pathId: 'fundamentals',
              onOpenLesson: (_, __) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrap(
            isAr: isAr,
            skin: skin,
            textScale: 1.4,
            child: DailyChallengeScreen(
              appController: appCtrl,
              gamificationController: gc,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrap(
            isAr: isAr,
            skin: skin,
            textScale: 1.4,
            child: AchievementsXpScreen(
              appController: appCtrl,
              gamificationController: gc,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        gc.dispose();
      });
    }
  });
}
