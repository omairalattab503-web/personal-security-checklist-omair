import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/onboarding/onboarding_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Onboarding displays 4 slides and navigates into Home Dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    final bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: NexaryxTheme.build(NexaryxSkin.instaLight),
        builder: (context, child) => AmbientMotionScope(
          enabled: false,
          child: child ?? const SizedBox.shrink(),
        ),
        home: OnboardingScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرحباً بك في CYBERELLE'), findsOneWidget);
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();

    expect(controller.onboardingCompleted, isTrue);
    expect(find.text('نبضك الأمني اليوم'), findsOneWidget);
  });

  testWidgets('Dashboard, Theme Studio, Library, Lesson Details, and Guides work cleanly', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    final bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    await tester.pumpWidget(
      NexaryxApp(controller: controller, animateAmbient: false, skipIntro: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('CYBERELLE'), findsOneWidget);
    expect(find.text('نبضك الأمني اليوم'), findsOneWidget);

    // Open Theme Studio and verify isolated Preview -> explicit Apply + Tajawal
    await tester.tap(find.byTooltip('الطابع والألوان'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الوضع الليلي'));
    await tester.pumpAndSettle();
    expect(controller.skin, NexaryxSkin.instaLight);
    await tester.ensureVisible(find.byKey(const ValueKey('sheet-theme-apply-btn')));
    await tester.tap(find.byKey(const ValueKey('sheet-theme-apply-btn')));
    await tester.pumpAndSettle();
    expect(controller.skin, NexaryxSkin.instaDark);
    await tester.ensureVisible(find.text('تجوّل'));
    await tester.tap(find.text('تجوّل'));
    await tester.pumpAndSettle();
    expect(controller.fontStyle, NexaryxFontStyle.tajawal);
    Navigator.of(tester.element(find.byKey(const ValueKey('sheet-theme-apply-btn')))).pop();
    await tester.pumpAndSettle();

    // Open unified Learning tab (TAB 02) and search
    await tester.tap(find.text('تعلّمي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'كلمة مرور');
    await tester.pumpAndSettle();
    expect(find.textContaining('الدروس المطابقة'), findsOneWidget);

    // Open Guides sub-tab inside Learning Hub and open first guide
    await tester.tap(find.textContaining('الأدلة ('));
    await tester.pumpAndSettle();
    expect(find.text('لماذا يهمّك الأمان الرقمي؟'), findsOneWidget);
    await tester.tap(find.text('لماذا يهمّك الأمان الرقمي؟'));
    await tester.pumpAndSettle();
    expect(find.text('نسخة عربية مختصرة'), findsOneWidget);
  });
}
