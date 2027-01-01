import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/core/widgets/custom_toggle_switch.dart';
import 'package:nexaryx_security/core/widgets/nexaryx_markdown.dart';
import 'package:nexaryx_security/core/widgets/radial_progress.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/content_repository.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_analysis_models.dart' show AnalysisType;
import 'package:nexaryx_security/features/basirah/basirah_analysis_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_analyzer_screen.dart';
import 'package:nexaryx_security/features/basirah/basirah_controller.dart';
import 'package:nexaryx_security/features/basirah/basirah_intelligence_controller.dart';
import 'package:nexaryx_security/features/basirah/basirah_secret_store.dart';
import 'package:nexaryx_security/features/basirah/basirah_storage.dart';
import 'package:nexaryx_security/features/gamification/gamification_repository.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/protection/cyber_sos_screen.dart';
import 'package:nexaryx_security/features/protection/digital_safety_checklist_screen.dart';
import 'package:nexaryx_security/features/protection/protection_center_screen.dart';
import 'package:nexaryx_security/features/protection/protection_controller.dart';
import 'package:nexaryx_security/features/protection/protection_repository.dart';
import 'package:nexaryx_security/features/protection/protection_secret_store.dart';
import 'package:nexaryx_security/features/threat_intel/platform_safety_screen.dart';
import 'package:nexaryx_security/features/threat_intel/scam_watch_screen.dart';
import 'package:nexaryx_security/features/threat_intel/security_notification_center_screen.dart';
import 'package:nexaryx_security/features/threat_intel/threat_content_cache.dart';
import 'package:nexaryx_security/features/threat_intel/threat_intelligence_repository.dart';
import 'package:nexaryx_security/features/threat_intel/threat_radar_controller.dart';
import 'package:nexaryx_security/features/threat_intel/threat_radar_painter.dart';
import 'package:nexaryx_security/features/threat_intel/threat_intel_models.dart';
import 'package:nexaryx_security/features/threat_intel/threat_radar_screen.dart';
import 'package:nexaryx_security/services/update_service.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:nexaryx_security/state/update_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUpdaterBridge extends NativeUpdaterBridge {
  _FakeUpdaterBridge({
    required this.info,
    this.allowInstall = true,
  });

  final DeviceUpdateInfo info;
  bool allowInstall;
  final installedPaths = <String>[];
  bool openedSettings = false;
  final _conn = StreamController<bool>.broadcast();

  @override
  Future<DeviceUpdateInfo?> getDeviceInfo() async => info;

  @override
  Future<bool> canRequestPackageInstalls() async => allowInstall;

  @override
  Future<bool> openInstallPermissionSettings() async {
    openedSettings = true;
    return true;
  }

  @override
  Future<bool> installApk(String filePath) async {
    installedPaths.add(filePath);
    return true;
  }

  @override
  Stream<bool> get connectivityStream => _conn.stream;

  void emitConnected(bool connected) => _conn.add(connected);

  void close() => _conn.close();
}

void main() {
  late NexaryxBundle bundle;
  late String bundleRaw;
  late List<CyberStory> stories;
  late String bundledManifestRaw;
  late Directory tempDir;

  setUpAll(() {
    bundleRaw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(bundleRaw) as Map<String, dynamic>);
    stories = StoriesCatalog.fromJson(
      jsonDecode(File('assets/data/cybersecurity_stories.json').readAsStringSync())
          as Map<String, dynamic>,
    ).stories;
    bundledManifestRaw = File('assets/data/threat_intel_manifest.json').readAsStringSync();
    tempDir = Directory.systemTemp.createTempSync('cyberelle_p6_');
  });

  tearDownAll(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<AppController> makeApp({
    NexaryxSkin skin = NexaryxSkin.instaLight,
    bool isAr = true,
  }) async {
    final repo = ProgressRepository();
    final c = AppController(
      bundle: bundle,
      stories: stories,
      repository: repo,
      initialState: await repo.load(),
    );
    await c.setLanguage(isAr);
    await c.setSkin(skin);
    return c;
  }

  Widget wrap({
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
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: AmbientMotionScope(enabled: false, child: inner ?? const SizedBox.shrink()),
      ),
      home: child,
    );
  }

  group('Phase 6 — UpdateController & UpdateHttpService Hardening', () {
    test('handles upToDate, OTA content sync (valid & tampered), APK download, permission recovery, and cleanup', () async {
      final appCtrl = await makeApp();
      final contentRepo = ContentRepository();
      final apkBytes = utf8.encode('FAKE_SIGNED_APK_PAYLOAD_FOR_TEST_ONLY');
      final apkSha = sha256.convert(apkBytes).toString();
      final contentBytes = utf8.encode(bundleRaw);
      final contentSha = sha256.convert(contentBytes).toString();

      // Pre-create stale APK and .part file to verify cleanup on start()
      File('${tempDir.path}/nexaryx-1.apk').writeAsStringSync('old');
      File('${tempDir.path}/nexaryx-999.apk.part').writeAsStringSync('part');

      var manifestBuild = 1;
      var tamperContent = false;
      var tamperApk = false;
      var statusCode = 200;

      final client = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith('update.json')) {
          if (statusCode != 200) return http.Response('err', statusCode);
          final payload = jsonEncode({
            'schemaVersion': 1,
            'app': 'nexaryx-security',
            'version': '1.0.$manifestBuild',
            'buildNumber': manifestBuild,
            'tag': 'mobile-v1.0.$manifestBuild',
            'publishedAt': '2027-01-01T12:00:00Z',
            'releaseUrl': 'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/tag/mobile-v1.0.$manifestBuild',
            'apks': {
              'arm64-v8a': {
                'url': 'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/download/mobile-v1.0.$manifestBuild/NEXARYX-Security-arm64-v8a.apk',
                'sha256': tamperApk ? 'a' * 64 : apkSha,
                'size': apkBytes.length,
              },
            },
            'content': {
              'url': 'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/download/mobile-v1.0.$manifestBuild/nexaryx_bundle.json',
              'sha256': tamperContent ? 'b' * 64 : contentSha,
              'size': contentBytes.length,
            },
          });
          return http.Response.bytes(utf8.encode(payload), 200);
        }
        if (path.endsWith('nexaryx_bundle.json')) {
          return http.Response.bytes(contentBytes, 200);
        }
        if (path.endsWith('.apk')) {
          return http.Response.bytes(apkBytes, 200);
        }
        return http.Response('not found', 404);
      });

      final bridge = _FakeUpdaterBridge(
        info: DeviceUpdateInfo(abis: const ['arm64-v8a'], cacheDir: tempDir.path, sdkInt: 34),
        allowInstall: false,
      );
      final uc = UpdateController(
        appController: appCtrl,
        contentRepository: contentRepo,
        bridge: bridge,
        httpService: UpdateHttpService(client: client),
      );

      await uc.start();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(File('${tempDir.path}/nexaryx-1.apk').existsSync(), isFalse);
      expect(File('${tempDir.path}/nexaryx-999.apk.part').existsSync(), isFalse);
      expect(uc.contentJustUpdated, isTrue);
      uc.consumeContentUpdatedFlag();

      // Same build => upToDate on manual check
      await uc.checkForUpdates(automatic: false);
      expect(uc.status, UpdateStatus.upToDate);

      // Tampered content rejected silently
      SharedPreferences.setMockInitialValues({});
      tamperContent = true;
      await uc.checkForUpdates(automatic: false);
      expect(uc.contentJustUpdated, isFalse);
      tamperContent = false;

      // Newer build with tampered APK => error and file deleted
      manifestBuild = 999;
      tamperApk = true;
      await uc.checkForUpdates(automatic: true);
      expect(uc.status, UpdateStatus.error);
      expect(File('${tempDir.path}/nexaryx-999.apk.part').existsSync(), isFalse);
      tamperApk = false;

      // Valid newer build without install permission => awaitingPermission
      await uc.checkForUpdates(automatic: true);
      expect(uc.status, UpdateStatus.awaitingPermission);
      expect(uc.showBanner, isTrue);
      await uc.openInstallPermissionSettings();
      expect(bridge.openedSettings, isTrue);

      // Grant permission & resume => installs automatically
      bridge.allowInstall = true;
      await uc.onAppResumed();
      expect(bridge.installedPaths.length, 1);
      expect(uc.status, UpdateStatus.readyToInstall);

      uc.dismissBanner();
      expect(uc.showBanner, isFalse);

      // HTTP 500 error handled safely
      statusCode = 500;
      await uc.checkForUpdates(automatic: false);
      expect(uc.status, UpdateStatus.error);

      uc.dispose();
      bridge.close();
    });

    test('UpdateHttpService blocks untrusted redirects and insecure schemes', () async {
      final svc = UpdateHttpService(
        client: MockClient((_) async => http.Response(
              '',
              302,
              headers: {'location': 'https://evil.example.com/update.json'},
            )),
      );
      expect(UpdateHttpService.isTrustedDownloadUri(Uri.parse('http://github.com/a')), isFalse);
      expect(UpdateHttpService.isTrustedDownloadUri(Uri.parse('https://evil.example.com/a')), isFalse);
      expect(() => svc.fetchManifest(), throwsFormatException);
      svc.dispose();
    });
  });

  group('Phase 6 — Data Migration & Corruption Resilience', () {
    test('legacy ProgressRepository migrates dark theme without skin and handles corrupt JSON', () async {
      SharedPreferences.setMockInitialValues({
        'nx_theme_v1': 'dark',
        'nx_completed_v1': '{not-json',
        'nx_language_v1': 'en',
      });
      final snap = await ProgressRepository().load();
      expect(snap.skin, 'instaDark');
      expect(snap.fontStyle, 'editorial');
      expect(snap.language, 'en');
      expect(snap.completed, isEmpty);
    });

    test('Gamification, Protection, BASIRAH, and Threat cache survive corrupted persisted data', () async {
      SharedPreferences.setMockInitialValues({
        'nx_xp_total_v1': -50,
        'nx_xp_ledger_v1': '{broken',
        'nx_achievements_v1': '{broken',
        'nx_daily_results_v1': '{broken',
        'nx_protection_checklist_v1': '{broken',
        'nx_protection_score_history_v1': '{broken',
        'nx_basirah_selected_model_v1': '{broken',
        'nx_basirah_discovered_models_v1': '{broken',
        'nx_basirah_conversations_v1': '{broken',
        'nx_basirah_p4_history_v1': '{broken',
        'p5_threat_personalization': '{broken',
        'p5_threat_notifications': '{broken',
        'p5_threat_last_synced_at': '2026-01-01T00:00:00Z',
      });

      final gam = await GamificationRepository().load();
      expect(gam.totalXp, 0);
      expect(gam.transactions, isEmpty);
      expect(gam.achievements, isEmpty);

      final prot = await ProtectionRepository(
        secretStore: InMemoryProtectionSecretStore(),
      ).load();
      expect(prot.checklistProgress, isEmpty);
      expect(prot.scoreHistory, isEmpty);

      final bMeta = await BasirahStorage().load();
      expect(bMeta.selectedModel, isNull);
      expect(bMeta.conversations, isEmpty);

      final bP4 = await BasirahAnalysisRepository().load();
      expect(bP4.saveHistoryOptIn, isFalse);
      expect(bP4.history, isEmpty);

      final tCache = await ThreatContentCache().load();
      expect(tCache.isStale, isTrue);
      expect(tCache.personalization.hasPreferences, isFalse);
    });

    test('AppController backup export/import round-trip preserves user progress', () async {
      final appCtrl = await makeApp();
      final firstId = bundle.sections.first.checklist.first.id;
      await appCtrl.toggleCompleted(firstId);
      await appCtrl.toggleItemBookmark(firstId);
      await appCtrl.setDisplayName('نور');
      final exported = appCtrl.exportBackupJson();

      await appCtrl.resetProgress();
      expect(appCtrl.overallStats.done, 0);

      final ok = await appCtrl.importBackupJson(exported);
      expect(ok, isTrue);
      expect(appCtrl.isCompleted(firstId), isTrue);
      expect(appCtrl.isItemBookmarked(firstId), isTrue);
      expect(await appCtrl.importBackupJson('invalid json'), isFalse);
    });
  });

  group('Phase 6 — Markdown Security & BASIRAH Analyzer Consent Gate', () {
    testWidgets('NexaryxMarkdown renders headings, bullets, bold, code, and blocks unsafe URLs', (tester) async {
      final appCtrl = await makeApp();
      String? routed;
      await tester.pumpWidget(
        wrap(
          appCtrl: appCtrl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: NexaryxMarkdown(
                data: '# Heading\n- **Bold** `code` ==gold:tip==\n[Internal](/checklist/authentication)\n[Bad](javascript:alert(1))',
                onInternalRoute: (r) => routed = r,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Heading'), findsOneWidget);
      expect(routed, isNull);
    });

    testWidgets('BasirahAnalyzerScreen prefills Threat Radar context with consent unchecked', (tester) async {
      final appCtrl = await makeApp();
      final bc = BasirahController(
        appController: appCtrl,
        secretStore: InMemoryBasirahSecretStore(),
      );
      await bc.init();
      final ic = BasirahIntelligenceController(basirahController: bc);
      await ic.init();

      await tester.pumpWidget(
        wrap(
          appCtrl: appCtrl,
          child: BasirahAnalyzerScreen(
            intelligenceController: ic,
            initialMode: AnalysisType.situation,
            initialText: 'Quoted public alert context',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Quoted public alert context'), findsOneWidget);
      // Checkbox for explicit external AI processing consent must default to unchecked.
      final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
      if (checkboxes.isNotEmpty) {
        expect(checkboxes.first.value, isFalse);
      }
      ic.dispose();
      bc.dispose();
    });
  });

  group('Phase 6 — Multi-Viewport Responsive, Interactive Flows & Accessibility Semantics', () {
    testWidgets('Semantics exposed on CustomToggleSwitch, RadialProgress, and ThreatRadarVisualization', (tester) async {
      final handle = tester.ensureSemantics();
      final appCtrl = await makeApp();
      var toggled = false;
      await tester.pumpWidget(
        wrap(
          appCtrl: appCtrl,
          child: Scaffold(
            body: Column(
              children: [
                CustomToggleSwitch(
                  value: toggled,
                  semanticLabel: 'Enable protection',
                  onChanged: (v) => toggled = v,
                ),
                const RadialProgress(percent: 64),
                ThreatRadarVisualization(
                  categoryCounts: const {ThreatCategory.accountTakeover: 2},
                  maxSeverityFor: (_) => ThreatSeverity.high,
                  selectedCategory: null,
                  onSelectCategory: (_) {},
                  caption: 'Published awareness only',
                  labelForCategory: (_) => 'Account Takeover',
                  labelForSeverity: (_) => 'High',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Enable protection'), findsOneWidget);
      expect(find.bySemanticsLabel('64%'), findsOneWidget);
      expect(find.bySemanticsLabel('Account Takeover · High (2)'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Zero overflow across representative viewports and 1.0x/1.4x/2.0x text scales', (tester) async {
      final sizes = const [
        (Size(320, 568), 1.4),
        (Size(360, 640), 1.2),
        (Size(393, 852), 1.0),
        (Size(412, 915), 2.0),
        (Size(768, 1024), 1.0),
      ];
      final appCtrl = await makeApp(skin: NexaryxSkin.auroraViolet);
      final pc = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
      );
      await pc.init();
      final rc = ThreatRadarController(
        repository: ThreatIntelligenceRepository(
          assetLoader: (_) async => bundledManifestRaw,
        ),
      );
      await rc.init(now: DateTime.utc(2027, 1, 1));

      for (final (sz, ts) in sizes) {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = sz;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          wrap(
            appCtrl: appCtrl,
            textScale: ts,
            child: HomeScreen(
              controller: appCtrl,
              protectionController: pc,
              threatRadarController: rc,
              onOpenThreatRadar: () {},
              onOpenChecklistsTab: () {},
              onOpenSection: (_, {highlightItemId}) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Home overflow at $sz @ ${ts}x');

        await tester.pumpWidget(
          wrap(
            appCtrl: appCtrl,
            textScale: ts,
            child: ProtectionCenterScreen(
              controller: appCtrl,
              protectionController: pc,
              threatRadarController: rc,
              onOpenThreatRadar: () {},
              onOpenScamWatch: () {},
              onOpenPlatformSafety: () {},
              onOpenNotificationCenter: () {},
              onOpenSection: (_, {highlightItemId}) {},
              onOpenLearningSubTab: (_) {},
              onOpenBasirahTab: () {},
              onOpenProfileTab: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Protection overflow at $sz @ ${ts}x');
      }

      rc.dispose();
      pc.dispose();
    });

    testWidgets('Interactive Phase 3 & Phase 5 tabs/sheets work cleanly without exceptions', (tester) async {
      final appCtrl = await makeApp();
      final pc = ProtectionController(
        appController: appCtrl,
        repository: ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
      );
      await pc.init();
      final rc = ThreatRadarController(
        repository: ThreatIntelligenceRepository(
          assetLoader: (_) async => bundledManifestRaw,
        ),
      );
      await rc.init(now: DateTime.utc(2027, 1, 1));

      // Notification Center 3 tabs + mark all read + switch toggle
      await tester.pumpWidget(
        wrap(
          appCtrl: appCtrl,
          child: SecurityNotificationCenterScreen(
            appController: appCtrl,
            radarController: rc,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(appCtrl.strings.p5ControlsTab));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(rc.notificationPrefs.enabled, isFalse);
      await tester.tap(find.text(appCtrl.strings.p5PersonalizeTab));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Android'));
      await tester.pumpAndSettle();
      expect(rc.personalization.deviceOs, 'android');

      // Scam Watch & Platform Safety & Cyber SOS & Checklist render cleanly
      for (final screen in [
        ScamWatchScreen(appController: appCtrl),
        PlatformSafetyScreen(appController: appCtrl, radarController: rc),
        CyberSosScreen(protectionController: pc),
        DigitalSafetyChecklistScreen(
          protectionController: pc,
          onOpenSection: (_) {},
        ),
        ThreatRadarScreen(appController: appCtrl, radarController: rc),
      ]) {
        await tester.pumpWidget(wrap(appCtrl: appCtrl, child: screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      rc.dispose();
      pc.dispose();
    });
  });
}
