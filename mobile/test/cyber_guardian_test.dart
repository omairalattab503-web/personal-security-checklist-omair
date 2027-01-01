import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/biometric/biometric_auth_controller.dart';
import 'package:nexaryx_security/features/biometric/cyber_guardian_screen.dart';
import 'package:nexaryx_security/features/home/digital_security_pulse_card.dart';
import 'package:nexaryx_security/features/settings/settings_screen.dart';
import 'package:nexaryx_security/features/shell/app_shell.dart';
import 'package:nexaryx_security/features/splash/splash_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBiometricGateway implements BiometricGateway {
  FakeBiometricGateway({
    this.availability = const BiometricAvailability(
      isSupported: true,
      canCheck: true,
      enrolledTypes: [BiometricType.fingerprint],
    ),
    this.result = true,
    this.errorToThrow,
  });

  BiometricAvailability availability;
  bool result;
  PlatformException? errorToThrow;
  int authCalls = 0;

  @override
  Future<BiometricAvailability> checkAvailability() async => availability;

  @override
  Future<bool> authenticateBiometricOnly({required String localizedReason}) async {
    authCalls++;
    if (errorToThrow != null) throw errorToThrow!;
    return result;
  }
}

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

  test('BiometricAuthenticationController handles success, fail, Face ID, lockout, unavailable, and notEnrolled', () async {
    final gw = FakeBiometricGateway(result: true);
    final ctrl = BiometricAuthenticationController(gateway: gw);

    // Success fingerprint
    expect(await ctrl.authenticate(reason: 'unlock'), isTrue);
    expect(ctrl.state, BiometricAuthState.success);
    expect(ctrl.kind, BiometricKind.fingerprint);

    // Failed attempt
    gw.result = false;
    expect(await ctrl.authenticate(reason: 'unlock'), isFalse);
    expect(ctrl.state, BiometricAuthState.failed);

    // Face ID detection
    gw.availability = const BiometricAvailability(
      isSupported: true,
      canCheck: true,
      enrolledTypes: [BiometricType.face],
    );
    gw.result = true;
    expect(await ctrl.authenticate(reason: 'unlock'), isTrue);
    expect(ctrl.kind, BiometricKind.face);

    // Temporary OS lockout
    gw.errorToThrow = PlatformException(code: auth_error.lockedOut);
    expect(await ctrl.authenticate(reason: 'unlock'), isFalse);
    expect(ctrl.state, BiometricAuthState.lockedOut);

    // Permanent OS lockout
    gw.errorToThrow = PlatformException(code: auth_error.permanentlyLockedOut);
    expect(await ctrl.authenticate(reason: 'unlock'), isFalse);
    expect(ctrl.state, BiometricAuthState.permanentlyLockedOut);

    // No enrolled biometrics
    gw.errorToThrow = null;
    gw.availability = const BiometricAvailability(
      isSupported: true,
      canCheck: true,
      enrolledTypes: [],
    );
    expect(await ctrl.authenticate(reason: 'unlock'), isFalse);
    expect(ctrl.state, BiometricAuthState.notEnrolled);

    // Hardware unavailable
    gw.availability = const BiometricAvailability(
      isSupported: false,
      canCheck: false,
      enrolledTypes: [],
    );
    expect(await ctrl.authenticate(reason: 'unlock'), isFalse);
    expect(ctrl.state, BiometricAuthState.unavailable);

    ctrl.dispose();
  });

  testWidgets('CyberGuardianScreen unlocks on real auth success and retries after failure', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    await controller.setDisplayName('سارة');
    final gw = FakeBiometricGateway(result: false);
    var unlocked = 0;

    await tester.pumpWidget(
      wrap(
        child: CyberGuardianScreen(
          controller: controller,
          gateway: gw,
          autoPrompt: false,
          onUnlocked: () => unlocked++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أهلاً بعودتك، سارة!'), findsOneWidget);
    expect(find.text('مساحتك الرقمية الآمنة بانتظارك.'), findsOneWidget);
    expect(find.text('ضعي إصبعك للتحقق من هويتك'), findsOneWidget);

    // Tap -> failure
    await tester.tap(find.byIcon(Icons.fingerprint_rounded));
    await tester.pumpAndSettle();
    expect(find.text('لم يكتمل التحقق من البصمة'), findsOneWidget);
    expect(unlocked, 0);

    // Retry -> success -> unlocks
    gw.result = true;
    await tester.tap(find.text('المحاولة مجدداً'));
    await tester.pumpAndSettle();
    expect(unlocked, 1);
  });

  testWidgets('CyberGuardianScreen handles Face ID and allows safe disable when unavailable/notEnrolled', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    await controller.setBiometricLockEnabled(true);

    // Face ID prompt
    final faceGw = FakeBiometricGateway(
      availability: const BiometricAvailability(
        isSupported: true,
        canCheck: true,
        enrolledTypes: [BiometricType.face],
      ),
    );
    await tester.pumpWidget(
      wrap(
        child: CyberGuardianScreen(
          key: const ValueKey('face'),
          controller: controller,
          gateway: faceGw,
          autoPrompt: false,
          onUnlocked: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('استخدمي بصمة الوجه للتحقق من هويتك'), findsOneWidget);

    // Not enrolled recovery does not delete progress
    final firstItemId = bundle.sections.first.checklist.first.id;
    await controller.toggleCompleted(firstItemId);

    final noEnrolledGw = FakeBiometricGateway(
      availability: const BiometricAvailability(
        isSupported: true,
        canCheck: true,
        enrolledTypes: [],
      ),
    );
    var unlocked = false;
    await tester.pumpWidget(
      wrap(
        child: CyberGuardianScreen(
          key: const ValueKey('not-enrolled'),
          controller: controller,
          gateway: noEnrolledGw,
          autoPrompt: false,
          onUnlocked: () => unlocked = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('لا توجد بصمة مسجلة'), findsOneWidget);
    await tester.tap(find.text('المتابعة مع تعطيل القفل'));
    await tester.pumpAndSettle();
    expect(unlocked, isTrue);
    expect(controller.biometricLockEnabled, isFalse);
    expect(controller.isCompleted(firstItemId), isTrue);
  });

  testWidgets('First-time activation in Settings requires explicit consent & biometric verification', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    final gw = FakeBiometricGateway(result: true);

    await tester.pumpWidget(
      wrap(
        child: ListenableBuilder(
          listenable: controller,
          builder: (_, __) => SettingsScreen(
            controller: controller,
            biometricGateway: gw,
            onOpenSection: (_, {highlightItemId}) {},
            onOpenArticle: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.text('قفل CYBER GUARDIAN الحيوي');
    await tester.scrollUntilVisible(
      toggle,
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    // Consent dialog shown
    expect(find.text('تفعيل CYBER GUARDIAN؟'), findsOneWidget);
    await tester.tap(find.text('موافقة وتفعيل'));
    await tester.pumpAndSettle();

    expect(gw.authCalls, 1);
    expect(controller.biometricLockEnabled, isTrue);
    final reloaded = await repo.load();
    expect(reloaded.biometricLockEnabled, isTrue);
  });

  testWidgets('SplashScreen routes to CyberGuardianScreen when enabled', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    await controller.completeOnboarding();
    await controller.setBiometricLockEnabled(true);
    final gw = FakeBiometricGateway(result: false);

    await tester.pumpWidget(
      wrap(
        child: SplashScreen(
          controller: controller,
          biometricGateway: gw,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1250));
    await tester.pumpAndSettle();
    expect(find.byType(CyberGuardianScreen), findsOneWidget);
  });

  testWidgets('AppShell re-locks with CyberGuardianScreen after background pause', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    await controller.completeOnboarding();
    await controller.setBiometricLockEnabled(true);
    final gw = FakeBiometricGateway(result: false);

    await tester.pumpWidget(
      wrap(
        child: AppShell(
          controller: controller,
          biometricGateway: gw,
          relockGraceDuration: Duration.zero,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CyberGuardianScreen), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(CyberGuardianScreen), findsOneWidget);
  });

  testWidgets('DigitalSecurityPulseCard displays real live progress and updates when a lesson is completed', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    await tester.pumpWidget(
      wrap(
        child: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (_, __) => DigitalSecurityPulseCard(
              controller: controller,
              onOpenSection: (_, {highlightItemId}) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('نبضك الأمني اليوم'), findsOneWidget);
    expect(find.text('0 من 258 درس مكتمل'), findsOneWidget);

    final firstStep = controller.nextRecommendedStep!;
    await controller.toggleCompleted(firstStep.item.id);
    await tester.pumpAndSettle();
    expect(find.text('1 من 258 درس مكتمل'), findsOneWidget);
  });

  testWidgets('Zero overflow on CyberGuardianScreen & DigitalSecurityPulseCard at 320x568 (1.4x)', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;

    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    final gw = FakeBiometricGateway();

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
          child: CyberGuardianScreen(
            controller: controller,
            gateway: gw,
            autoPrompt: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'CyberGuardian overflow (isAr=$isAr)');

      await tester.pumpWidget(
        wrap(
          isAr: isAr,
          skin: skin,
          textScale: 1.4,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: DigitalSecurityPulseCard(
                controller: controller,
                onOpenSection: (_, {highlightItemId}) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'PulseCard overflow (isAr=$isAr)');
    }
  });
}
