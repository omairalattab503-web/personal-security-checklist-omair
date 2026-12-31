import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/settings/developer_screen.dart';
import 'package:nexaryx_security/features/settings/developer_services_data.dart';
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
  });

  Widget wrapScreen({
    required Widget child,
    required bool isAr,
    required NexaryxSkin skin,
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
    for (var i = 0; i < 35 && finder.evaluate().isEmpty; i++) {
      await tester.drag(verticalScroll, const Offset(0, -320));
      await tester.pumpAndSettle();
    }
    for (var i = 0; i < 35 && finder.evaluate().isEmpty; i++) {
      await tester.drag(verticalScroll, const Offset(0, 320));
      await tester.pumpAndSettle();
    }
    expect(finder, findsWidgets, reason: 'Could not find "$text" after scrolling');
    await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  test('services data contains 4 categories and exactly 46 services (22 + 8 + 8 + 8)', () {
    expect(developerServiceCategories.length, 4);
    expect(developerServiceCategories[0].serviceCount, 22);
    expect(developerServiceCategories[0].isPrimary, isTrue);
    expect(developerServiceCategories[0].subGroups.length, 4);
    expect(developerServiceCategories[1].serviceCount, 8);
    expect(developerServiceCategories[2].serviceCount, 8);
    expect(developerServiceCategories[3].serviceCount, 8);
    expect(totalDeveloperServicesCount, 46);
  });

  testWidgets('displays exact identity, services heading, and expands/collapses all 4 categories', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    await tester.pumpWidget(
      wrapScreen(
        isAr: true,
        skin: NexaryxSkin.instaLight,
        child: DeveloperScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    // Exact Arabic identity
    expect(find.text('م. عمير العطاب'), findsOneWidget);
    expect(find.text('خبير الأمن السيبراني واختبار الاختراق'), findsOneWidget);
    expect(
      find.text(
        'متخصص في الأمن السيبراني وتطوير الحلول التقنية، أهتم بحماية الأنظمة الرقمية وتحليل التهديدات الأمنية، إلى جانب تصميم وتطوير التطبيقات والمواقع الإلكترونية وبناء حلول مبتكرة باستخدام تقنيات الذكاء الاصطناعي.',
      ),
      findsOneWidget,
    );
    expect(find.text('خدماتي التقنية'), findsOneWidget);
    expect(find.text('حلول تقنية متكاملة تجمع بين الأمن والإبداع والابتكار.'), findsOneWidget);

    // Cybersecurity expanded by default with sub-groups
    await scrollToText(tester, 'اختبار الاختراق (Penetration Testing)');
    expect(find.text('اختبار الاختراق (Penetration Testing)'), findsOneWidget);
    await scrollToText(tester, 'استخبارات التهديدات السيبرانية (Threat Intelligence)');
    expect(find.text('استخبارات التهديدات السيبرانية (Threat Intelligence)'), findsOneWidget);

    // Expand Software & Web Development
    await scrollToText(tester, 'تطوير البرمجيات ومواقع الويب');
    expect(find.text('تطوير مواقع الويب الاحترافية'), findsNothing);
    await tester.tap(find.text('تطوير البرمجيات ومواقع الويب'));
    await tester.pumpAndSettle();
    await scrollToText(tester, 'تطوير لوحات التحكم الإدارية (Admin Dashboards)');
    expect(find.text('تطوير لوحات التحكم الإدارية (Admin Dashboards)'), findsOneWidget);

    // Collapse Software & Web Development again
    await scrollToText(tester, 'تطوير البرمجيات ومواقع الويب');
    await tester.tap(find.text('تطوير البرمجيات ومواقع الويب'));
    await tester.pumpAndSettle();
    expect(find.text('تطوير مواقع الويب الاحترافية'), findsNothing);

    // Expand Mobile Application Development
    await scrollToText(tester, 'تطوير تطبيقات الموبايل');
    await tester.tap(find.text('تطوير تطبيقات الموبايل'));
    await tester.pumpAndSettle();
    await scrollToText(tester, 'تطوير التطبيقات باستخدام Flutter');
    expect(find.text('تطوير التطبيقات باستخدام Flutter'), findsOneWidget);

    // Expand Artificial Intelligence
    await scrollToText(tester, 'الذكاء الاصطناعي');
    await tester.tap(find.text('الذكاء الاصطناعي'));
    await tester.pumpAndSettle();
    await scrollToText(tester, 'تطوير أدوات ذكية للأمن السيبراني');
    expect(find.text('تطوير أدوات ذكية للأمن السيبراني'), findsOneWidget);
  });

  testWidgets('contact buttons activate only when real URLs are configured', (tester) async {
    final opened = <String>[];
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    // 1. Default config: only GitHub active
    await tester.pumpWidget(
      wrapScreen(
        isAr: true,
        skin: NexaryxSkin.instaLight,
        child: DeveloperScreen(
          controller: controller,
          onOpenUrl: (url) async {
            opened.add(url);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await scrollToText(tester, 'لديك مشروع أو فكرة تقنية؟');
    expect(find.text('لديك مشروع أو فكرة تقنية؟'), findsOneWidget);
    expect(find.text('دعنا نحول أفكارك إلى حلول تقنية مبتكرة وآمنة.'), findsOneWidget);

    for (final label in ['واتساب', 'البريد الإلكتروني', 'لينكدإن', 'الموقع الشخصي']) {
      await scrollToText(tester, label);
      await tester.tap(find.text(label));
      await tester.pump();
    }
    expect(opened, isEmpty);

    await scrollToText(tester, 'GitHub');
    await tester.tap(find.text('GitHub'));
    await tester.pump();
    expect(opened, ['https://github.com/omairalattab503-web']);

    // 2. Fully configured config: all 5 channels active
    opened.clear();
    const customConfig = DeveloperContactConfig(
      whatsappUrl: 'https://wa.me/966500000000',
      email: 'contact@example.com',
      linkedInUrl: 'https://linkedin.com/in/example',
      githubUrl: 'https://github.com/omairalattab503-web',
      portfolioUrl: 'https://example.com',
    );
    await tester.pumpWidget(
      wrapScreen(
        isAr: true,
        skin: NexaryxSkin.instaDark,
        child: DeveloperScreen(
          controller: controller,
          contactConfig: customConfig,
          onOpenUrl: (url) async {
            opened.add(url);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['واتساب', 'البريد الإلكتروني', 'لينكدإن', 'GitHub', 'الموقع الشخصي']) {
      await scrollToText(tester, label);
      await tester.tap(find.text(label));
      await tester.pump();
    }
    expect(opened, [
      'https://wa.me/966500000000',
      'mailto:contact@example.com',
      'https://linkedin.com/in/example',
      'https://github.com/omairalattab503-web',
      'https://example.com',
    ]);
  });

  testWidgets('zero overflow across 320x568 (1.4x), 390x844, and 768x1024 with all categories expanded', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    final cases = [
      (const Size(320, 568), true, NexaryxSkin.instaLight, 1.4, '320x568 AR Light 1.4x'),
      (const Size(320, 568), false, NexaryxSkin.instaDark, 1.4, '320x568 EN Dark 1.4x'),
      (const Size(390, 844), true, NexaryxSkin.instaLight, 1.0, '390x844 AR Light'),
      (const Size(768, 1024), true, NexaryxSkin.instaDark, 1.0, '768x1024 AR Dark'),
    ];

    for (final (size, isAr, skin, scale, label) in cases) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await controller.setLanguage(isAr);
      await controller.setSkin(skin);

      await tester.pumpWidget(
        wrapScreen(
          isAr: isAr,
          skin: skin,
          textScale: scale,
          child: DeveloperScreen(
            key: ValueKey(label),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand remaining 3 categories
      for (final cat in developerServiceCategories.skip(1)) {
        final title = cat.title(isAr);
        await scrollToText(tester, title);
        await tester.tap(find.text(title).first);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull, reason: 'Overflow in $label');
    }
  });
}
