import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/utils/link_launcher.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/protection/cyber_sos_catalog.dart';
import 'package:nexaryx_security/features/protection/cyber_sos_screen.dart';
import 'package:nexaryx_security/features/protection/digital_safety_checklist_screen.dart';
import 'package:nexaryx_security/features/protection/incident_workflow_screen.dart';
import 'package:nexaryx_security/features/protection/protection_checklist_catalog.dart';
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
    final storiesJson = jsonDecode(storiesRaw) as Map<String, dynamic>;
    stories = (storiesJson['stories'] as List)
        .map((e) => CyberStory.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<AppController> makeAppController({
    NexaryxSkin skin = NexaryxSkin.instaLight,
    bool isAr = true,
    String displayName = 'سارة',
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
    await c.setDisplayName(displayName);
    return c;
  }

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

  group('Phase 3 — Catalog Integrity & Data Safety', () {
    test('all 32 checklist items link to valid existing bundle sections with unique IDs', () {
      expect(DigitalSafetyChecklistCatalog.all.length, 32);
      final ids = <String>{};
      for (final item in DigitalSafetyChecklistCatalog.all) {
        expect(ids.add(item.id), isTrue, reason: 'Duplicate checklist ID: ${item.id}');
        expect(
          bundle.sectionBySlug(item.linkedSectionSlug),
          isNotNull,
          reason: 'Invalid section slug ${item.linkedSectionSlug} on ${item.id}',
        );
      }

      final totalWeight = ProtectionCategoriesCatalog.all
          .fold<int>(0, (acc, c) => acc + c.defaultWeight);
      expect(totalWeight, 100);
      expect(bundle.totalItems, 258);
    });

    test('Cyber SOS covers all 6 incident categories with blackmail & minor safety rules', () {
      expect(CyberSosCatalog.all.length, 6);
      final bm = CyberSosCatalog.byId('blackmail_extortion');
      expect(bm, isNotNull);
      expect(bm!.isBlackmailCategory, isTrue);
      expect(bm.hasMinorSafetyNotice, isTrue);

      final avoidText = bm
          .stepsInPhase(IncidentPhase.avoid)
          .map((s) => '${s.titleAr} ${s.detailAr} ${s.titleEn} ${s.detailEn}')
          .join(' ');
      expect(avoidText.contains('لا تدفعي'), isTrue);
      expect(avoidText.toLowerCase().contains('never pay'), isTrue);
      expect(avoidText.toLowerCase().contains('never download'), isTrue);

      // Default emergency preset must NEVER invent a phone number
      const defaults = TrustedContactConfiguration();
      expect(defaults.countryCode, VerifiedCountryPreset.customCode);
      expect(defaults.localEmergencyNumber, isEmpty);
      expect(defaults.contactPhone, isEmpty);
      expect(defaults.isConfigured, isFalse);
    });

    test('phone sanitizer rejects control characters and invalid inputs', () {
      expect(LinkLauncher.sanitizePhoneNumber('+966 50-123-4567'), '+966501234567');
      expect(LinkLauncher.sanitizePhoneNumber('911'), '911');
      expect(LinkLauncher.sanitizePhoneNumber('12'), '');
      expect(LinkLauncher.sanitizePhoneNumber('911\n123'), '');
      expect(LinkLauncher.sanitizePhoneNumber('abc'), '');
    });
  });

  group('Phase 3 — Checklist, Security Score, History & Persistence', () {
    test('checklist progress, score math, history updates, and persistence survive restart', () async {
      final appCtrl = await makeAppController();
      final secretStore = InMemoryProtectionSecretStore();
      var clock = DateTime(2027, 1, 1, 10, 0);

      final pc1 = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: secretStore),
        now: () => clock,
      );
      await pc1.init();

      expect(pc1.securityScore.overall, 0);
      expect(pc1.overallChecklistStats.unassessed, 32);

      // Complete all 6 account security items (weight 25% => overall score = 25)
      final accItems = DigitalSafetyChecklistCatalog.byCategory(
          ProtectionCategoryId.accountSecurity);
      for (final item in accItems) {
        clock = clock.add(const Duration(minutes: 1));
        await pc1.setItemStatus(item.id, ChecklistItemStatus.completed);
      }

      expect(pc1.categoryChecklistStats(ProtectionCategoryId.accountSecurity).completionPercent, 100);
      expect(pc1.securityScore.overall, 25);
      expect(pc1.securityScore.strengths.map((b) => b.category.id),
          contains(ProtectionCategoryId.accountSecurity));
      expect(pc1.scoreHistory.entries.length, greaterThanOrEqualTo(2));
      expect(pc1.scoreHistory.latest!.score, 25);

      // Mark one backup item as needsReview (partial credit 0.4) and one as N/A
      final bakItems = DigitalSafetyChecklistCatalog.byCategory(
          ProtectionCategoryId.backupRecovery);
      await pc1.setItemStatus(bakItems[0].id, ChecklistItemStatus.needsReview);
      await pc1.setItemStatus(bakItems[1].id, ChecklistItemStatus.notApplicable);
      expect(pc1.categoryChecklistStats(ProtectionCategoryId.backupRecovery).applicable, 3);
      expect(pc1.securityScore.overall, greaterThan(25));

      // Restart simulation: reload from SharedPreferences
      final pc2 = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: secretStore),
        now: () => clock,
      );
      await pc2.init();
      expect(pc2.securityScore.overall, pc1.securityScore.overall);
      expect(pc2.statusOf(accItems.first.id), ChecklistItemStatus.completed);
      expect(pc2.statusOf(bakItems[1].id), ChecklistItemStatus.notApplicable);
      expect(pc2.scoreHistory.entries.length, pc1.scoreHistory.entries.length);

      // Reassess clears checklist but preserves score history
      final priorHistoryLen = pc2.scoreHistory.entries.length;
      await pc2.resetChecklistForReassessment();
      expect(pc2.overallChecklistStats.unassessed, 32);
      expect(pc2.securityScore.overall, 0);
      expect(pc2.scoreHistory.entries.length, priorHistoryLen);
    });
  });

  group('Phase 3 — Encrypted Local Privacy & Deletion', () {
    test('trusted contact and incident sessions are stored ONLY in secure store and fully deletable', () async {
      final appCtrl = await makeAppController();
      final secretStore = InMemoryProtectionSecretStore();
      final pc = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: secretStore),
      );
      await pc.init();

      await pc.saveTrustedContact(
        const TrustedContactConfiguration(
          contactName: 'أختي',
          contactPhone: '+966500000000',
          countryCode: 'SA',
          localEmergencyNumber: '911',
        ),
      );

      final session = await pc.startOrResumeSession('blackmail_extortion');
      await pc.toggleSessionStep(session.id, 'bm_first_1');
      await pc.setImmediateSafetyConfirmed(session.id, true);
      await pc.updateSessionNote(session.id, 'ملاحظة خاصة');

      // Ensure ordinary SharedPreferences NEVER holds trusted contacts or incident notes
      final prefs = await SharedPreferences.getInstance();
      final allPlainValues = prefs
          .getKeys()
          .map((k) => prefs.get(k)?.toString() ?? '')
          .join(' ');
      expect(allPlainValues.contains('+966500000000'), isFalse);
      expect(allPlainValues.contains('ملاحظة خاصة'), isFalse);
      expect(allPlainValues.contains('blackmail_extortion'), isFalse);

      // Secure store holds encrypted payload
      expect(secretStore.rawContactJson, isNotNull);
      expect(secretStore.rawSessionsJson, isNotNull);

      // Prepared SOS message never leaks private note
      final sosMsg = pc.buildPreparedSosMessage(
        isAr: true,
        category: CyberSosCatalog.byId('blackmail_extortion'),
      );
      expect(sosMsg.contains('ملاحظة خاصة'), isFalse);

      // Reload verifies persistence
      final pcReload = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: secretStore),
      );
      await pcReload.init();
      expect(pcReload.trustedContact.contactPhone, '+966500000000');
      expect(pcReload.activeSessionFor('blackmail_extortion')?.completedStepIds,
          contains('bm_first_1'));

      // Delete all incident data removes sessions completely from secure store
      await pcReload.deleteAllIncidentData();
      expect(pcReload.incidentSessions, isEmpty);
      expect(secretStore.rawSessionsJson, isNull);
    });
  });

  group('Phase 3 — SOS Confirmation Gating & Blackmail Workflow UI', () {
    testWidgets('call & SMS never fire automatically without explicit user confirmation', (tester) async {
      final appCtrl = await makeAppController();
      final pc = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
      );
      await pc.init();
      await pc.saveTrustedContact(
        const TrustedContactConfiguration(
          contactName: 'منى',
          contactPhone: '+966501112223',
          countryCode: 'SA',
          localEmergencyNumber: '911',
        ),
      );

      var dialCalls = 0;
      var smsCalls = 0;
      await tester.pumpWidget(
        wrapScreen(
          appCtrl: appCtrl,
          child: CyberSosScreen(
            protectionController: pc,
            onCallPhone: (_) async {
              dialCalls++;
              return true;
            },
            onShareSms: (_, {phoneNumber}) async {
              smsCalls++;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tapping call opens confirmation dialog first — zero automatic calls
      await tester.tap(find.text('اتصال بالشخص الموثوق').first);
      await tester.pumpAndSettle();
      expect(dialCalls, 0);
      expect(find.text('تأكيد فتح الاتصال'), findsOneWidget);

      // Cancel keeps dialCalls at 0
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(dialCalls, 0);

      // Preview & share opens preview dialog — zero automatic SMS
      await tester.tap(find.text('معاينة ومشاركة رسالة SOS'));
      await tester.pumpAndSettle();
      expect(smsCalls, 0);
      expect(find.text('معاينة رسالة SOS قبل المشاركة'), findsOneWidget);

      // Explicit confirmation triggers composer callback
      await tester.tap(find.text('فتح تطبيق الرسائل'));
      await tester.pumpAndSettle();
      expect(smsCalls, 1);
    });

    testWidgets('blackmail workflow shows critical safety & child-protection banners', (tester) async {
      final appCtrl = await makeAppController();
      final pc = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
      );
      await pc.init();

      await tester.pumpWidget(
        wrapScreen(
          appCtrl: appCtrl,
          child: IncidentWorkflowScreen(
            category: CyberSosCatalog.byId('blackmail_extortion')!,
            protectionController: pc,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('قواعد سلامة حاسمة — لستِ المذنبة'), findsOneWidget);
      expect(find.text('تنبيه حماية القاصرين'), findsOneWidget);
    });
  });

  group('Phase 3 — All 4 Themes × Responsive (320×568 @ 1.4x)', () {
    for (final skin in NexaryxSkin.values) {
      testWidgets('zero overflow on ProtectionCenter, Checklist, Score & CyberSos (${skin.name})', (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;

        final isAr = skin != NexaryxSkin.obsidianGold;
        final appCtrl = await makeAppController(
          skin: skin,
          isAr: isAr,
          displayName: isAr ? 'ليلى' : 'Layla',
        );
        final pc = ProtectionController(
          appController: appCtrl,
          repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
        );
        await pc.init();

        final screens = [
          ProtectionCenterScreen(
            controller: appCtrl,
            protectionController: pc,
            onOpenSection: (_, {highlightItemId}) {},
            onOpenLearningSubTab: (_) {},
            onOpenBasirahTab: () {},
            onOpenProfileTab: () {},
          ),
          DigitalSafetyChecklistScreen(protectionController: pc),
          SecurityScoreScreen(protectionController: pc),
          CyberSosScreen(protectionController: pc),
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
      });
    }
  });
}
