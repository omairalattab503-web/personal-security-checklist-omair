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

  test('bundle contains all 12 sections, 258 items, and 5 articles with unique IDs', () {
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

  test('AppController computes progress excluding ignored items and picks next essential step', () async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    final firstStep = controller.nextRecommendedStep;
    expect(firstStep, isNotNull);
    expect(firstStep!.item.priority.toLowerCase(), 'essential');
    final initialTotal = controller.overallStats.total;

    await controller.toggleCompleted(firstStep.item.id);
    expect(controller.overallStats.done, 1);
    expect(controller.overallStats.total, initialTotal);
    expect(controller.nextRecommendedStep?.item.id, isNot(firstStep.item.id));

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
        themeMode: 'light',
        skin: 'rosePearl',
        fontStyle: 'tajawal',
      ),
    );
    final decoded = BackupCodec.tryDecode(encoded);
    expect(decoded, isNotNull);
    expect(decoded!.completed['use-a-strong-password'], isTrue);
    expect(decoded.ignored['avoid-sharing-passwords'], isTrue);
    expect(decoded.bookmarks.length, 2);
    expect(decoded.language, 'en');
    expect(decoded.themeMode, 'light');
    expect(decoded.skin, 'rosePearl');
    expect(decoded.fontStyle, 'tajawal');

    expect(BackupCodec.tryDecode('not json'), isNull);
    expect(BackupCodec.tryDecode('{"app":"other"}'), isNull);
    expect(BackupCodec.tryDecode('{"app":"nexaryx-security"}'), isNull);
  });

  test('AppController switches language, skins, and computes security rank', () async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    expect(controller.isAr, isTrue);
    expect(controller.skin, NexaryxSkin.obsidianGold);
    expect(controller.securityRankIndex, 0);

    await controller.setLanguage(false);
    await controller.setSkin(NexaryxSkin.auroraViolet);
    expect(controller.skin, NexaryxSkin.auroraViolet);
    expect(controller.themeMode, ThemeMode.dark);

    await controller.setSkin(NexaryxSkin.rosePearl);
    expect(controller.skin, NexaryxSkin.rosePearl);
    expect(controller.themeMode, ThemeMode.light);

    await controller.toggleQuickTheme();
    expect(controller.skin, NexaryxSkin.auroraViolet);

    await controller.setSkin(NexaryxSkin.cyberEmerald);
    expect(controller.skin, NexaryxSkin.cyberEmerald);

    expect(controller.fontStyle, NexaryxFontStyle.alexandria);
    await controller.setFontStyle(NexaryxFontStyle.cairo);
    expect(controller.fontStyle, NexaryxFontStyle.cairo);
    await controller.setFontStyle(NexaryxFontStyle.tajawal);
    expect(controller.fontStyle, NexaryxFontStyle.tajawal);

    expect(controller.isAr, isFalse);
    expect(controller.strings.tabHome, 'Home');

    final snapshot = await repo.load();
    expect(snapshot.skin, 'cyberEmerald');
    expect(snapshot.fontStyle, 'tajawal');
  });
}
