import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/utils/link_launcher.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/shell/app_shell.dart';
import 'package:nexaryx_security/features/stories/stories_screen.dart';
import 'package:nexaryx_security/features/stories/story_detail_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() {
    final bundleRaw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(bundleRaw) as Map<String, dynamic>);

    final storiesRaw = File('assets/data/cybersecurity_stories.json').readAsStringSync();
    stories = StoriesCatalog.fromJson(jsonDecode(storiesRaw) as Map<String, dynamic>).stories;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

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

  Future<void> scrollToText(WidgetTester tester, String text) async {
    final verticalScroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ).first;
    final finder = find.text(text);
    for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
      await tester.drag(verticalScroll, const Offset(0, -320));
      await tester.pumpAndSettle();
    }
    expect(finder, findsWidgets, reason: 'Could not find "$text"');
    await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  test('catalog contains all 9 documented stories, unique images on disk, 3 quizzes each, and safe URLs', () {
    expect(stories.length, 9);
    expect(bundle.totalItems, 258, reason: 'Existing 258 checklist items must remain intact');

    final seenIds = <String>{};
    final seenImages = <String>{};
    final byId = <String, CyberStory>{};

    for (final s in stories) {
      expect(seenIds.add(s.id), isTrue, reason: 'Duplicate story id: ${s.id}');
      expect(seenImages.add(s.imageAsset), isTrue, reason: 'Reused image asset: ${s.imageAsset}');
      expect(File(s.imageAsset).existsSync(), isTrue, reason: 'Missing image file: ${s.imageAsset}');
      expect(s.titleAr.trim().isNotEmpty, isTrue);
      expect(s.titleEn.trim().isNotEmpty, isTrue);
      expect(s.summaryAr.trim().isNotEmpty, isTrue);
      expect(s.whatHappened.trim().isNotEmpty, isTrue);
      expect(s.howItHappened.trim().isNotEmpty, isTrue);
      expect(s.contributingFactors.trim().isNotEmpty, isTrue);
      expect(s.impact.trim().isNotEmpty, isTrue);
      expect(s.discoveryAndResponse.trim().isNotEmpty, isTrue);
      expect(s.keyFacts.isNotEmpty, isTrue);
      expect(s.lessonsLearned.isNotEmpty, isTrue);
      expect(s.howToProtect.isNotEmpty, isTrue);
      expect(s.whatWouldYouDo.isNotEmpty, isTrue);
      expect(s.preventionChecklist.isNotEmpty, isTrue);
      expect(s.quiz.length, 3, reason: 'Expected 3 quiz questions for ${s.id}');
      for (final q in s.quiz) {
        expect(q.optionsAr.length, greaterThanOrEqualTo(3));
        expect(q.correctIndex, inInclusiveRange(0, q.optionsAr.length - 1));
        expect(q.explanationAr.trim().isNotEmpty, isTrue);
      }
      expect(s.references.isNotEmpty, isTrue);
      for (final ref in s.references) {
        expect(
          LinkLauncher.isSafeExternalUrl(ref.url),
          isTrue,
          reason: 'Unsafe reference URL: ${ref.url}',
        );
      }
      byId[s.id] = s;
    }

    // Verify accurate incident status classifications
    expect(byId['arup-2024-deepfake-fraud']!.status, IncidentStatus.financialFraud);
    expect(byId['arup-2024-deepfake-fraud']!.isAiPowered, isTrue);
    expect(byId['ai-voice-cloning-2019']!.status, IncidentStatus.financialFraud);
    expect(byId['ai-voice-cloning-2019']!.isAiPowered, isTrue);
    expect(byId['ferrari-2024-voice-attempt']!.status, IncidentStatus.thwartedAttempt);
    expect(byId['ferrari-2024-voice-attempt']!.isAiPowered, isTrue);
    expect(byId['wpp-2024-deepfake-attempt']!.status, IncidentStatus.thwartedAttempt);
    expect(byId['wpp-2024-deepfake-attempt']!.isAiPowered, isTrue);
    expect(byId['rsa-2011-spear-phishing']!.status, IncidentStatus.confirmedBreach);
    expect(byId['twitter-2020-vishing']!.status, IncidentStatus.confirmedBreach);
    expect(byId['twilio-2022-smishing']!.status, IncidentStatus.confirmedBreach);
    expect(byId['uber-2022-mfa-fatigue']!.status, IncidentStatus.confirmedBreach);
    expect(byId['caesars-2023-vendor-social-engineering']!.status, IncidentStatus.confirmedBreach);

    // All 3 main categories are represented
    expect(stories.map((s) => s.category).toSet(), StoryCategory.values.toSet());
  });

  testWidgets('StoriesScreen supports search, category filters, bookmarks, and persistence', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      stories: stories,
      repository: repo,
      initialState: await repo.load(),
    );
    CyberStory? opened;

    await tester.pumpWidget(
      wrap(
        child: ListenableBuilder(
          listenable: controller,
          builder: (_, __) => StoriesScreen(
            controller: controller,
            onOpenStory: (s) => opened = s,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('قصص اختراق من الواقع'), findsWidgets);
    expect(find.text('Real-World Cybersecurity Stories'), findsOneWidget);

    // Filter by AI & Deepfakes category
    final aiChip = find.text('هجمات الذكاء الاصطناعي والتزييف العميق');
    await tester.ensureVisible(aiChip);
    await tester.pumpAndSettle();
    await tester.tap(aiChip);
    await tester.pumpAndSettle();
    expect(controller.searchStories('', category: StoryCategory.aiDeepfakes).length, 4);

    // Search for Arup (scroll back up so lazy ListView remounts TextField)
    final verticalScroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ).first;
    for (var i = 0; i < 6 && find.byType(TextField).evaluate().isEmpty; i++) {
      await tester.drag(verticalScroll, const Offset(0, 350));
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(TextField), 'Arup');
    await tester.pumpAndSettle();
    expect(find.textContaining('Arup'), findsWidgets);

    // Bookmark and verify Saved filter + persistence
    final arup = stories.firstWhere((s) => s.id == 'arup-2024-deepfake-fraud');
    await controller.toggleStoryBookmark(arup.id);
    await tester.pumpAndSettle();
    expect(controller.isStoryBookmarked(arup.id), isTrue);

    final reloaded = await repo.load();
    expect(reloaded.bookmarks.contains(AppController.storyBookmarkKey(arup.id)), isTrue);

    // Opening story triggers callback
    await scrollToText(tester, arup.titleAr);
    await tester.tap(find.text(arup.titleAr).first);
    await tester.pump();
    expect(opened?.id, arup.id);
  });

  testWidgets('StoryDetailScreen marks read, evaluates 3-question quiz with explanations, and opens references', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      stories: stories,
      repository: repo,
      initialState: await repo.load(),
    );
    final openedUrls = <String>[];
    final arup = stories.firstWhere((s) => s.id == 'arup-2024-deepfake-fraud');

    await tester.pumpWidget(
      wrap(
        child: StoryDetailScreen(
          controller: controller,
          story: arup,
          onOpenUrl: (url) async {
            openedUrls.add(url);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.isStoryRead(arup.id), isTrue);

    await scrollToText(tester, 'اختبري وعيك الأمني');
    for (final q in arup.quiz) {
      final correctOption = q.optionsAr[q.correctIndex];
      await scrollToText(tester, correctOption);
      await tester.tap(find.text(correctOption).first);
      await tester.pumpAndSettle();
      await scrollToText(tester, q.explanationAr);
      expect(find.text(q.explanationAr), findsOneWidget);
    }

    await scrollToText(tester, 'نتيجتكِ: 3 من 3');
    expect(find.text('نتيجتكِ: 3 من 3'), findsOneWidget);

    // Reset quiz
    await scrollToText(tester, 'إعادة الاختبار');
    await tester.tap(find.text('إعادة الاختبار'));
    await tester.pumpAndSettle();
    expect(find.text('نتيجتكِ: 3 من 3'), findsNothing);

    // Open official reference link
    final refTitle = arup.references.first.titleAr;
    await scrollToText(tester, refTitle);
    await tester.tap(find.text(refTitle));
    await tester.pump();
    expect(openedUrls, [arup.references.first.url]);
  });

  testWidgets('Zero overflow on StoriesScreen, StoryDetailScreen, and 5-tab AppShell at 320x568 (1.4x)', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;

    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      stories: stories,
      repository: repo,
      initialState: await repo.load(),
    );

    for (final (isAr, skin) in [
      (true, NexaryxSkin.instaLight),
      (false, NexaryxSkin.instaDark),
    ]) {
      await controller.setLanguage(isAr);
      await controller.setSkin(skin);

      await tester.pumpWidget(
        wrap(
          isAr: isAr,
          skin: skin,
          textScale: 1.4,
          child: StoriesScreen(
            controller: controller,
            onOpenStory: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'StoriesScreen overflow (isAr=$isAr)');

      await tester.pumpWidget(
        wrap(
          isAr: isAr,
          skin: skin,
          textScale: 1.4,
          child: StoryDetailScreen(
            controller: controller,
            story: stories.first,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'StoryDetailScreen overflow (isAr=$isAr)');

      await tester.pumpWidget(
        wrap(
          isAr: isAr,
          skin: skin,
          textScale: 1.4,
          child: AppShell(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'AppShell 5-tab overflow (isAr=$isAr)');
    }
  });
}
