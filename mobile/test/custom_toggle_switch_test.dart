import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/theme/nexaryx_colors.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/core/widgets/custom_toggle_switch.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/checklists/checklists_screen.dart';
import 'package:nexaryx_security/features/checklists/section_detail_screen.dart';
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

  testWidgets('CustomToggleSwitch toggles ON/OFF, reports Semantics, and respects disabled state', (tester) async {
    var value = false;
    await tester.pumpWidget(
      wrap(
        child: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Center(
              child: CustomToggleSwitch(
                value: value,
                semanticLabel: 'اختبار المفتاح',
                onChanged: (next) => setState(() => value = next),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final switchFinder = find.byType(CustomToggleSwitch);
    expect(switchFinder, findsOneWidget);
    final semanticsBefore = tester.getSemantics(switchFinder);
    expect(semanticsBefore.flagsCollection.isToggled, Tristate.isFalse);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(value, isTrue);
    final semanticsAfter = tester.getSemantics(switchFinder);
    expect(semanticsAfter.flagsCollection.isToggled, Tristate.isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(value, isFalse);

    // Disabled state ignores taps and exposes disabled semantics
    await tester.pumpWidget(
      wrap(
        child: Scaffold(
          body: Center(
            child: CustomToggleSwitch(
              value: false,
              semanticLabel: 'معطل',
              onChanged: null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final disabledSwitch = find.byType(CustomToggleSwitch);
    expect(tester.widget<CustomToggleSwitch>(disabledSwitch).onChanged, isNull);
    expect(tester.getSemantics(disabledSwitch).flagsCollection.isEnabled, Tristate.isFalse);
    await tester.tap(disabledSwitch);
    await tester.pumpAndSettle();
  });

  testWidgets('ChecklistsScreen uses CustomToggleSwitch with independent persistent state and zero Checkboxes', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    await tester.pumpWidget(
      wrap(
        child: ListenableBuilder(
          listenable: controller,
          builder: (_, __) => ChecklistsScreen(
            controller: controller,
            onOpenSection: (_, {highlightItemId}) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(CustomToggleSwitch), findsWidgets);

    final firstItem = bundle.sections.first.checklist[0];
    final secondItem = bundle.sections.first.checklist[1];

    // Toggle first item ON
    await tester.tap(find.byType(CustomToggleSwitch).at(0));
    await tester.pumpAndSettle();

    expect(controller.isCompleted(firstItem.id), isTrue);
    expect(controller.isCompleted(secondItem.id), isFalse);

    // Verify persisted in SharedPreferences
    final reloaded = await repo.load();
    expect(reloaded.completed[firstItem.id], isTrue);
    expect(reloaded.completed[secondItem.id] ?? false, isFalse);

    // Toggle first item back OFF
    await tester.tap(find.byType(CustomToggleSwitch).at(0));
    await tester.pumpAndSettle();
    expect(controller.isCompleted(firstItem.id), isFalse);
  });

  testWidgets('SectionDetailScreen replaces Checkbox, handles ignored items, and triggers celebration', (tester) async {
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );
    final section = bundle.sections.first;
    final firstItem = section.checklist[0];
    final secondItem = section.checklist[1];
    var celebrated = 0;

    // Pre-ignore second item
    await controller.toggleIgnored(secondItem.id);

    await tester.pumpWidget(
      wrap(
        child: SectionDetailScreen(
          controller: controller,
          section: section,
          onInternalRoute: (_) {},
          onCelebrate: () => celebrated++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsNothing);

    Future<Finder> scrollToSwitch(String label) async {
      final verticalScroll = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ).first;
      final finder = find.byWidgetPredicate(
        (w) => w is CustomToggleSwitch && w.semanticLabel == label,
      );
      for (var i = 0; i < 25 && finder.evaluate().isEmpty; i++) {
        await tester.drag(verticalScroll, const Offset(0, -320));
        await tester.pumpAndSettle();
      }
      expect(finder, findsOneWidget);
      await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
      await tester.pumpAndSettle();
      return finder;
    }

    final firstSwitch = await scrollToSwitch(firstItem.ar.point);
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    expect(controller.isCompleted(firstItem.id), isTrue);
    expect(celebrated, 1);

    // Ignored item switch is disabled
    final secondSwitch = await scrollToSwitch(secondItem.ar.point);
    await tester.tap(secondSwitch);
    await tester.pumpAndSettle();
    expect(controller.isCompleted(secondItem.id), isFalse);
  });

  testWidgets('Zero overflow on ChecklistsScreen & SectionDetailScreen at 320x568 (1.4x) AR Light & EN Dark', (tester) async {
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
          child: ChecklistsScreen(
            controller: controller,
            onOpenSection: (_, {highlightItemId}) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Checklists overflow (isAr=$isAr)');

      await tester.pumpWidget(
        wrap(
          isAr: isAr,
          skin: skin,
          textScale: 1.4,
          child: SectionDetailScreen(
            controller: controller,
            section: bundle.sections.first,
            onInternalRoute: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'SectionDetail overflow (isAr=$isAr)');
    }
  });
}
