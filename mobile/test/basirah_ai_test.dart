import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_activation_card.dart';
import 'package:nexaryx_security/features/basirah/basirah_chat_screen.dart';
import 'package:nexaryx_security/features/basirah/basirah_controller.dart';
import 'package:nexaryx_security/features/basirah/basirah_models.dart';
import 'package:nexaryx_security/features/basirah/basirah_secret_store.dart';
import 'package:nexaryx_security/features/basirah/basirah_settings_screen.dart';
import 'package:nexaryx_security/features/basirah/basirah_system_prompt.dart';
import 'package:nexaryx_security/features/basirah/gemini_api_client.dart';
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
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<AppController> makeAppController({String displayName = ''}) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    if (displayName.isNotEmpty) {
      await controller.setDisplayName(displayName);
    }
    return controller;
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

  http.Response jsonUtf8(Map<String, dynamic> body, {int status = 200}) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  Map<String, dynamic> modelsPage({
    required List<Map<String, dynamic>> models,
    String? nextPageToken,
  }) =>
      {
        'models': models,
        if (nextPageToken != null) 'nextPageToken': nextPageToken,
      };

  Map<String, dynamic> generateOk(String text) => {
        'candidates': [
          {
            'content': {
              'role': 'model',
              'parts': [
                {'text': text},
              ],
            },
          },
        ],
      };

  group('BasirahSystemPrompt (versioned & personalized)', () {
    test('includes version, all 12 sections, 24 domains, safety boundaries, and developer credit', () {
      expect(BasirahSystemPrompt.version, '1.0.0');
      final prompt = BasirahSystemPrompt.build(userDisplayName: 'ملاك');

      for (var i = 1; i <= 12; i++) {
        expect(prompt.contains('## $i.'), isTrue, reason: 'Missing section $i');
      }
      for (var d = 1; d <= 24; d++) {
        expect(prompt.contains('\n$d. '), isTrue, reason: 'Missing domain $d');
      }
      expect(prompt, contains('BASIRAH AI'));
      expect(prompt, contains('المستشار السيبراني الذكي'));
      expect(prompt, contains('م. عمير العطاب'));
      expect(prompt, contains('مختص الأمن السيبراني والذكاء الاصطناعي'));
      expect(prompt, contains('Current registered display name: ملاك'));
      expect(prompt, contains('Do NOT repeat the user\'s name in every sentence'));
      expect(prompt, contains('Never pretend to have scanned the user\'s phone'));
      expect(prompt, contains('Never ask the user to share passwords'));
    });

    test('sanitizes unsafe characters and never inserts developer name when missing', () {
      expect(BasirahSystemPrompt.sanitizeDisplayName('  عصماء\n<script>  '), 'عصماء script');
      expect(BasirahSystemPrompt.sanitizeDisplayName('   '), isNull);
      expect(BasirahSystemPrompt.sanitizeDisplayName(null), isNull);

      final emptyPrompt = BasirahSystemPrompt.build(userDisplayName: '');
      expect(emptyPrompt, contains('Current registered display name: UNAVAILABLE'));
      expect(emptyPrompt, contains('Never use the application developer\'s name as the user\'s name'));
      expect(emptyPrompt, isNot(contains('Current registered display name: م. عمير العطاب')));
    });
  });

  group('GeminiApiClient (REST header, dynamic discovery, error mapping)', () {
    test('sends x-goog-api-key header (never query param), paginates, and filters generateContent only', () async {
      final seenRequests = <http.Request>[];
      final client = MockClient((req) async {
        seenRequests.add(req);
        if (req.url.path.endsWith('/models') && !req.url.queryParameters.containsKey('pageToken')) {
          return jsonUtf8(modelsPage(
            models: [
              {
                'name': 'models/alpha-chat',
                'displayName': 'Alpha Chat',
                'supportedGenerationMethods': ['generateContent', 'countTokens'],
              },
              {
                'name': 'models/embedding-only',
                'displayName': 'Embedding Model',
                'supportedGenerationMethods': ['embedContent'],
              },
            ],
            nextPageToken: 'page-2',
          ));
        }
        return jsonUtf8(modelsPage(
          models: [
            {
              'name': 'models/beta-flash',
              'displayName': 'Beta Flash',
              'supportedGenerationMethods': ['generateContent'],
            },
          ],
        ));
      });

      final api = GeminiApiClient(client: client);
      final models = await api.listConversationalModels('SECRET-TEST-KEY-123');
      expect(models.length, 2);
      expect(models.map((m) => m.name), ['models/alpha-chat', 'models/beta-flash']);
      expect(seenRequests.length, 2);
      for (final req in seenRequests) {
        expect(req.headers['x-goog-api-key'], 'SECRET-TEST-KEY-123');
        expect(req.url.queryParameters.containsKey('key'), isFalse);
        expect(req.url.toString(), isNot(contains('SECRET-TEST-KEY-123')));
      }
      api.dispose();
    });

    test('maps invalid key, unsupported model, rate limit, quota, blocked response, network error and redacts secret', () async {
      const secret = 'AIzaSECRETKEY999';

      // Invalid API key (400 API_KEY_INVALID) + secret redaction check
      final invalidApi = GeminiApiClient(
        client: MockClient((_) async => jsonUtf8({
              'error': {
                'status': 'INVALID_ARGUMENT',
                'message': 'API key not valid: $secret',
                'details': [
                  {'reason': 'API_KEY_INVALID'},
                ],
              },
            }, status: 400)),
      );
      try {
        await invalidApi.listConversationalModels(secret);
        fail('Expected GeminiApiException');
      } on GeminiApiException catch (e) {
        expect(e.errorState, BasirahConnectionState.invalidApiKey);
        expect(e.safeMessage, isNot(contains(secret)));
        expect(e.safeMessage, contains('[REDACTED]'));
      }
      invalidApi.dispose();

      // Unsupported model (404)
      final badModelApi = GeminiApiClient(
        client: MockClient((_) async => jsonUtf8({
              'error': {'status': 'NOT_FOUND', 'message': 'Model not found'},
            }, status: 404)),
      );
      await expectLater(
        badModelApi.generateContent(
          apiKey: secret,
          modelName: 'models/retired-model',
          systemInstruction: 'sys',
          history: [
            BasirahMessage(id: '1', role: BasirahRole.user, text: 'hi', timestamp: DateTime.now()),
          ],
        ),
        throwsA(isA<GeminiApiException>()
            .having((e) => e.errorState, 'state', BasirahConnectionState.modelUnavailable)),
      );
      badModelApi.dispose();

      // Rate limit (429) vs Quota exceeded (429)
      final rateApi = GeminiApiClient(
        client: MockClient((_) async => jsonUtf8({
              'error': {'status': 'RESOURCE_EXHAUSTED', 'message': 'Too many requests'},
            }, status: 429)),
      );
      await expectLater(
        rateApi.listConversationalModels(secret),
        throwsA(isA<GeminiApiException>()
            .having((e) => e.errorState, 'state', BasirahConnectionState.rateLimited)),
      );
      rateApi.dispose();

      final quotaApi = GeminiApiClient(
        client: MockClient((_) async => jsonUtf8({
              'error': {'status': 'RESOURCE_EXHAUSTED', 'message': 'Quota exceeded for billing'},
            }, status: 429)),
      );
      await expectLater(
        quotaApi.listConversationalModels(secret),
        throwsA(isA<GeminiApiException>()
            .having((e) => e.errorState, 'state', BasirahConnectionState.quotaExceeded)),
      );
      quotaApi.dispose();

      // Blocked / empty candidate
      final blockedApi = GeminiApiClient(
        client: MockClient((_) async => jsonUtf8({'candidates': []})),
      );
      await expectLater(
        blockedApi.generateContent(
          apiKey: secret,
          modelName: 'models/alpha-chat',
          systemInstruction: 'sys',
          history: [
            BasirahMessage(id: '1', role: BasirahRole.user, text: 'hi', timestamp: DateTime.now()),
          ],
        ),
        throwsA(isA<GeminiApiException>()
            .having((e) => e.errorState, 'state', BasirahConnectionState.blockedResponse)),
      );
      blockedApi.dispose();

      // Network failure
      final netApi = GeminiApiClient(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        netApi.listConversationalModels(secret),
        throwsA(isA<GeminiApiException>()
            .having((e) => e.errorState, 'state', BasirahConnectionState.networkError)),
      );
      netApi.dispose();
    });
  });

  group('BasirahController (lifecycle, security, chat & personalization)', () {
    test('rejects empty key, verifies real connection, never stores API key in SharedPreferences, persists across restart, replaces & removes key', () async {
      final appCtrl = await makeAppController(displayName: 'ملاك');
      final secretStore = InMemoryBasirahSecretStore();
      final capturedSystemInstructions = <String>[];

      final client = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/models')) {
          return jsonUtf8(modelsPage(models: [
            {
              'name': 'models/custom-pro',
              'displayName': 'Alpha Pro',
              'supportedGenerationMethods': ['generateContent'],
            },
            {
              'name': 'models/custom-broken',
              'displayName': 'Zzz Broken Model',
              'supportedGenerationMethods': ['generateContent'],
            },
            {
              'name': 'models/custom-embed',
              'displayName': 'Embed Only',
              'supportedGenerationMethods': ['embedContent'],
            },
          ]));
        }
        if (req.url.path.contains('custom-broken')) {
          return jsonUtf8({
            'error': {'status': 'NOT_FOUND', 'message': 'Model unavailable'},
          }, status: 404);
        }
        final decoded = jsonDecode(utf8.decode(req.bodyBytes)) as Map<String, dynamic>;
        final sysParts = ((decoded['systemInstruction'] as Map)['parts'] as List);
        capturedSystemInstructions.add((sysParts.first as Map)['text'] as String);
        final longArabic = 'أهلاً ملاك! هذه رسالة تعليمية مفصلة حول التصيد الإلكتروني. ' * 12;
        return jsonUtf8(generateOk(longArabic));
      });

      final ctrl = BasirahController(
        appController: appCtrl,
        secretStore: secretStore,
        apiClient: GeminiApiClient(client: client),
      );
      await ctrl.init();

      // Empty key rejected
      expect(await ctrl.testConnection(apiKeyOverride: '   '), isFalse);
      expect(ctrl.connectionState, BasirahConnectionState.emptyKey);
      expect(ctrl.isReady, isFalse);

      // Valid key discovers ONLY generateContent models and verifies via real generation
      expect(await ctrl.testConnection(apiKeyOverride: 'REAL-LIKE-KEY-001'), isTrue);
      expect(ctrl.isReady, isTrue);
      expect(ctrl.connectionState, BasirahConnectionState.connected);
      expect(ctrl.discoveredModels.length, 2);
      expect(ctrl.selectedModel?.name, 'models/custom-pro');

      // API key NEVER written to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        final rawVal = prefs.get(k)?.toString() ?? '';
        expect(rawVal, isNot(contains('REAL-LIKE-KEY-001')));
      }

      // Send message with personalized name "ملاك"
      await ctrl.sendMessage('كيف أكتشف التصيد؟');
      expect(ctrl.currentMessages.length, 2);
      expect(capturedSystemInstructions.last, contains('Current registered display name: ملاك'));
      expect(ctrl.currentMessages.last.text, contains('أهلاً ملاك!'));

      // Update profile name -> next turn dynamically synchronized to "عصماء"
      await appCtrl.setDisplayName('عصماء');
      await ctrl.regenerateLastResponse();
      expect(capturedSystemInstructions.last, contains('Current registered display name: عصماء'));

      // Restart persistence check
      final restarted = BasirahController(
        appController: appCtrl,
        secretStore: secretStore,
        apiClient: GeminiApiClient(client: client),
      );
      await restarted.init();
      expect(restarted.isReady, isTrue);
      expect(restarted.conversations.length, 1);
      expect(restarted.selectedModel?.name, 'models/custom-pro');

      // Selecting an unavailable model marks connection unverified safely
      final broken = restarted.discoveredModels.firstWhere((m) => m.name == 'models/custom-broken');
      expect(await restarted.selectModel(broken), isFalse);
      expect(restarted.connectionState, BasirahConnectionState.modelUnavailable);
      expect(restarted.isReady, isFalse);

      // Replace API key clears old verification until re-tested
      await restarted.saveApiKey('NEW-KEY-002');
      expect(restarted.isReady, isFalse);
      expect(restarted.discoveredModels, isEmpty);

      // Remove API key clears everything cleanly
      await restarted.removeApiKey();
      expect(restarted.hasApiKey, isFalse);
      expect(restarted.isReady, isFalse);
      expect(await secretStore.readApiKey(), isNull);

      ctrl.dispose();
      restarted.dispose();
    });
  });

  group('BASIRAH AI UI & Responsive Tests (320×568 @ 1.4x)', () {
    testWidgets('ActivationCard switches between setup, active, and hidden states', (tester) async {
      final appCtrl = await makeAppController(displayName: 'ملاك');
      final secretStore = InMemoryBasirahSecretStore();
      final client = MockClient((req) async {
        if (req.method == 'GET') {
          return jsonUtf8(modelsPage(models: [
            {
              'name': 'models/live-flash',
              'displayName': 'Live Flash',
              'supportedGenerationMethods': ['generateContent'],
            },
          ]));
        }
        return jsonUtf8(generateOk('جاهز'));
      });
      final bc = BasirahController(
        appController: appCtrl,
        secretStore: secretStore,
        apiClient: GeminiApiClient(client: client),
      );
      await bc.init();

      var settingsTapped = 0;
      var chatTapped = 0;
      await tester.pumpWidget(
        wrap(
          child: Scaffold(
            body: BasirahActivationCard(
              basirahController: bc,
              onOpenChat: () => chatTapped++,
              onOpenSettings: () => settingsTapped++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unconfigured shows setup prompt
      expect(find.text('إعداد بصيرة AI'), findsOneWidget);
      await tester.tap(find.text('إعداد بصيرة AI'));
      expect(settingsTapped, 1);
      expect(chatTapped, 0);

      // Verified shows online active card + model name
      await bc.testConnection(apiKeyOverride: 'VALID-KEY');
      await tester.pumpAndSettle();
      expect(find.text('مستشارك الذكي في الأمن السيبراني.'), findsOneWidget);
      expect(find.text('Live Flash'), findsOneWidget);
      await tester.tap(find.text('بدء المحادثة'));
      expect(chatTapped, 1);

      // Disabled hides card
      await bc.setCardEnabled(false);
      await tester.pumpAndSettle();
      expect(find.text('بصيرة AI'), findsNothing);
      bc.dispose();
    });

    testWidgets('SettingsScreen & ChatScreen render cleanly with zero overflow at 320x568 (1.4x) AR Light & EN Dark', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;

      final appCtrl = await makeAppController(displayName: 'ملاك');
      final secretStore = InMemoryBasirahSecretStore();
      final client = MockClient((req) async {
        if (req.method == 'GET') {
          return jsonUtf8(modelsPage(models: [
            {
              'name': 'models/live-flash',
              'displayName': 'Live Flash',
              'supportedGenerationMethods': ['generateContent'],
            },
          ]));
        }
        return jsonUtf8(generateOk('أهلاً ملاك! هذه خطوات حماية حساباتك.'));
      });
      final bc = BasirahController(
        appController: appCtrl,
        secretStore: secretStore,
        apiClient: GeminiApiClient(client: client),
      );
      await bc.init();

      // AR Light Settings screen
      await tester.pumpWidget(
        wrap(
          isAr: true,
          skin: NexaryxSkin.instaLight,
          textScale: 1.4,
          child: BasirahSettingsScreen(basirahController: bc),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('إعدادات بصيرة AI'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(TextField),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'UI-TEST-KEY');
      await tester.ensureVisible(find.text('فحص الاتصال'));
      await tester.tap(find.text('فحص الاتصال'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('تم الاتصال بنجاح.'),
        -160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('تم الاتصال بنجاح.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // AR Light Chat screen (empty state with personalized greeting & 6 chips)
      await tester.pumpWidget(
        wrap(
          isAr: true,
          skin: NexaryxSkin.instaLight,
          textScale: 1.4,
          child: BasirahChatScreen(basirahController: bc),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('أهلاً ملاك! كيف أقدر أساعدك اليوم في رحلتك نحو الأمان الرقمي؟'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('كيف أكتشف رسائل التصيد؟'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('كيف أكتشف رسائل التصيد؟')),
        alignment: 0.3,
      );
      await tester.pumpAndSettle();
      expect(find.text('كيف أكتشف رسائل التصيد؟'), findsOneWidget);

      await tester.tap(find.text('كيف أكتشف رسائل التصيد؟'));
      await tester.pumpAndSettle();
      expect(find.textContaining('أهلاً ملاك! هذه خطوات حماية حساباتك.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // EN Dark Chat screen
      await appCtrl.setLanguage(false);
      await tester.pumpWidget(
        wrap(
          isAr: false,
          skin: NexaryxSkin.instaDark,
          textScale: 1.4,
          child: BasirahChatScreen(basirahController: bc),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      bc.dispose();
    });
  });
}
