import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App boots in Arabic RTL, switches skins/language, searches and opens articles', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    final bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    await tester.pumpWidget(NexaryxApp(controller: controller, animateAmbient: false));
    await tester.pumpAndSettle();

    // Default Arabic RTL home view with security rank
    expect(find.text('NEXARYX'), findsOneWidget);
    expect(find.text('تقدّمك العام'), findsOneWidget);
    expect(find.text('بداية الرحلة'), findsOneWidget);

    // Open Theme Studio bottom sheet and switch to Rose Pearl & Aurora Violet
    await tester.tap(find.byTooltip('اختر طابعك'));
    await tester.pumpAndSettle();
    expect(find.text('أورورا بنفسجي'), findsOneWidget);
    expect(find.text('روز بيرل'), findsOneWidget);
    expect(find.text('زمردي رقمي'), findsOneWidget);
    await tester.tap(find.text('أورورا بنفسجي'));
    await tester.pumpAndSettle();
    expect(controller.skin, NexaryxSkin.auroraViolet);
    await tester.tap(find.text('روز بيرل'));
    await tester.pumpAndSettle();
    expect(controller.skin, NexaryxSkin.rosePearl);
    await tester.ensureVisible(find.text('كايرو'));
    await tester.tap(find.text('كايرو'));
    await tester.pumpAndSettle();
    expect(controller.fontStyle, NexaryxFontStyle.cairo);
    await tester.ensureVisible(find.text('تجوّل'));
    await tester.tap(find.text('تجوّل'));
    await tester.pumpAndSettle();
    expect(controller.fontStyle, NexaryxFontStyle.tajawal);
    Navigator.of(tester.element(find.text('أورورا بنفسجي'))).pop();
    await tester.pumpAndSettle();

    // Toggle to English
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Overall progress'), findsOneWidget);

    // Switch back to Arabic and navigate to Checklists tab
    await tester.tap(find.text('عربي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('قوائم الأمان'));
    await tester.pumpAndSettle();

    // Search for an item
    await tester.enterText(find.byType(TextField), 'كلمة مرور');
    await tester.pumpAndSettle();
    expect(find.textContaining('التوصيات المطابقة'), findsOneWidget);

    // Navigate to Articles tab and open first article
    await tester.tap(find.text('المقالات'));
    await tester.pumpAndSettle();
    expect(find.text('لماذا يهمّك الأمان الرقمي؟'), findsOneWidget);
    await tester.tap(find.text('لماذا يهمّك الأمان الرقمي؟'));
    await tester.pumpAndSettle();
    expect(find.text('نسخة عربية مختصرة'), findsOneWidget);
  });
}
