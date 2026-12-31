import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/core/widgets/nexaryx_logo.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/basirah/basirah_system_prompt.dart';
import 'package:nexaryx_security/features/biometric/biometric_auth_controller.dart';
import 'package:nexaryx_security/features/biometric/cyber_guardian_screen.dart';
import 'package:nexaryx_security/features/splash/splash_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopBioGateway implements BiometricGateway {
  @override
  Future<BiometricAvailability> checkAvailability() async =>
      const BiometricAvailability(
        isSupported: true,
        canCheck: true,
        enrolledTypes: [],
      );

  @override
  Future<bool> authenticateBiometricOnly({required String localizedReason}) async => false;
}

void main() {
  late NexaryxBundle bundle;

  setUpAll(() {
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('CYBERELLE brand assets, master icon, adaptive foreground & verified variation exist', () {
    for (final path in [
      'assets/icon/app_icon.png',
      'assets/icon/app_icon_foreground.png',
      'assets/images/app_icon_preview.webp',
      'assets/images/cyberelle/cyberelle_hero_wide.webp',
      'assets/images/cyberelle/cyberelle_icon_portrait.webp',
      'assets/images/cyberelle/cyberelle_celebration.webp',
    ]) {
      final f = File(path);
      expect(f.existsSync(), isTrue, reason: 'Missing asset: $path');
      expect(f.lengthSync(), greaterThan(5000), reason: 'Asset too small: $path');
    }
  });

  test('Brand separation: CYBERELLE app, BASIRAH AI advisor, Developer credit & unchanged themes', () {
    final prompt = BasirahSystemPrompt.build(userDisplayName: 'ملاك');
    expect(prompt, contains('CYBERELLE'));
    expect(prompt, contains('BASIRAH AI'));
    expect(prompt, contains('م. عمير العطاب'));

    // Ensure all 4 approved themes are completely unmodified
    expect(NexaryxPalette.instaLight.surface, const Color(0xFFFFF9FC));
    expect(NexaryxPalette.instaLight.gold, const Color(0xFFD62976));
    expect(NexaryxPalette.instaDark.surface, const Color(0xFF11091D));
    expect(NexaryxPalette.auroraViolet.surface, const Color(0xFF0B0918));
    expect(NexaryxPalette.obsidianGold.surface, const Color(0xFF09090D));
  });

  testWidgets('SplashScreen displays CYBERELLE branding, taglines, zero overflow at 320x568 (1.4x) and preserves CyberGuardian routing', (tester) async {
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
    await controller.completeOnboarding();
    await controller.setBiometricLockEnabled(true);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: NexaryxTheme.build(NexaryxSkin.instaLight),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.4),
          ),
          child: AmbientMotionScope(
            enabled: false,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: SplashScreen(
          controller: controller,
          biometricGateway: _NoopBioGateway(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('CYBERELLE'), findsOneWidget);
    expect(find.text('Her Digital World. Her Power.'), findsOneWidget);
    expect(find.text('عالمك الرقمي أكثر أماناً، ووعيك هو قوتك.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Advances to CyberGuardianScreen seamlessly
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byType(CyberGuardianScreen), findsOneWidget);
  });

  testWidgets('NexaryxLogo renders CYBERELLE wordmark in primary & secondary variants', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NexaryxTheme.build(NexaryxSkin.instaDark),
        home: const Scaffold(
          body: Column(
            children: [
              NexaryxLogo(size: 32, variant: NexaryxLogoVariant.primary),
              NexaryxLogo(size: 48, variant: NexaryxLogoVariant.secondary),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CYBERELLE'), findsNWidgets(2));
  });
}
