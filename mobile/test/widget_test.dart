import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/l10n/app_strings.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/user_state.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NexaryxBundle bundle;

  setUpAll(() {
    final file = File('assets/data/nexaryx_bundle.json');
    expect(file.existsSync(), isTrue, reason: 'nexaryx_bundle.json must exist');
    final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    bundle = NexaryxBundle.fromJson(decoded);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('bundle preserves all 12 sections, 258 items, and 5 articles with unique IDs', () {
    expect(bundle.sections.length, 12);
    expect(bundle.totalItems, 258);
    expect(bundle.articles.length, 5);

    final sectionSlugs = <String>{};
    final itemIds = <String>{};
    for (final section in bundle.sections) {
      expect(sectionSlugs.add(section.slug), isTrue);
      expect(section.ar.title.isNotEmpty, isTrue);
      expect(section.en.title.isNotEmpty, isTrue);
      for (final item in section.checklist) {
        expect(itemIds.add(item.id), isTrue, reason: 'Duplicate item ID: ${item.id}');
        expect(item.ar.point.isNotEmpty, isTrue);
        expect(item.en.point.isNotEmpty, isTrue);
      }
    }
    for (final article in bundle.articles) {
      expect(article.ar.title.isNotEmpty, isTrue);
      expect(article.en.title.isNotEmpty, isTrue);
      expect(article.ar.body.isNotEmpty, isTrue);
      expect(article.en.body.isNotEmpty, isTrue);
    }
  });

  test('normalizeSearch strips Arabic diacritics and unifies letter variants', () {
    expect(normalizeSearch('المُصَادَقَةُ'), equals(normalizeSearch('المصادقه')));
    expect(normalizeSearch('أمان إلكتروني آمن'), equals(normalizeSearch('امان الكتروني امن')));
    expect(normalizeSearch('  Two   Factor  '), equals('two factor'));
  });

  test('AppController computes progress, viewed history, daily tip, and achievements', () async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    expect(controller.dailyTip.item.id.isNotEmpty, isTrue);
    expect(controller.achievements.length, 5);
    expect(controller.achievements.first.unlocked, isFalse);

    final firstStep = controller.nextRecommendedStep;
    expect(firstStep, isNotNull);
    final initialTotal = controller.overallStats.total;

    await controller.markItemViewed(firstStep!.item.id);
    expect(controller.isItemViewed(firstStep.item.id), isTrue);
    expect(controller.recentLessons.first.item.id, firstStep.item.id);

    await controller.toggleCompleted(firstStep.item.id);
    expect(controller.overallStats.done, 1);
    expect(controller.overallStats.total, initialTotal);
    expect(controller.achievements.first.unlocked, isTrue);

    await controller.toggleIgnored(firstStep.item.id);
    expect(controller.overallStats.done, 0);
    expect(controller.overallStats.ignored, 1);
    expect(controller.overallStats.total, initialTotal - 1);
  });

  test('BackupCodec round-trips valid state and rejects malformed payloads', () {
    final encoded = BackupCodec.encode(
      const BackupPayload(
        completed: {'use-a-strong-password': true},
        ignored: {'avoid-sharing-passwords': true},
        bookmarks: {'item:enable-2-factor-authentication', 'article:short-list'},
        language: 'en',
        themeMode: 'dark',
        skin: 'instaDark',
        fontStyle: 'tajawal',
      ),
    );
    final decoded = BackupCodec.tryDecode(encoded);
    expect(decoded, isNotNull);
    expect(decoded!.completed['use-a-strong-password'], isTrue);
    expect(decoded.ignored['avoid-sharing-passwords'], isTrue);
    expect(decoded.bookmarks.length, 2);
    expect(decoded.language, 'en');
    expect(decoded.skin, 'instaDark');
    expect(decoded.fontStyle, 'tajawal');

    expect(BackupCodec.tryDecode('not json'), isNull);
    expect(BackupCodec.tryDecode('{"app":"other"}'), isNull);
  });

  test('AppController defaults to instaLight, switches skins & fonts, and persists', () async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    expect(controller.isAr, isTrue);
    expect(controller.skin, NexaryxSkin.instaLight);
    expect(controller.themeMode, ThemeMode.light);
    expect(controller.fontStyle, NexaryxFontStyle.editorial);
    expect(controller.securityRankIndex, 0);

    await controller.setSkin(NexaryxSkin.instaDark);
    expect(controller.skin, NexaryxSkin.instaDark);
    expect(controller.themeMode, ThemeMode.dark);

    await controller.toggleQuickTheme();
    expect(controller.skin, NexaryxSkin.instaLight);

    await controller.setSkin(NexaryxSkin.auroraViolet);
    await controller.setFontStyle(NexaryxFontStyle.tajawal);
    await controller.setLanguage(false);
    await controller.setDisplayName('Sara');
    await controller.completeOnboarding();

    final snapshot = await repo.load();
    expect(snapshot.skin, 'auroraViolet');
    expect(snapshot.fontStyle, 'tajawal');
    expect(snapshot.language, 'en');
    expect(snapshot.displayName, 'Sara');
    expect(snapshot.onboardingCompleted, isTrue);
  });
}
