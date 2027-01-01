import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/nexaryx_theme.dart';
import 'core/widgets/animated_ui.dart';
import 'features/basirah/basirah_controller.dart';
import 'features/gamification/gamification_controller.dart';
import 'features/protection/protection_controller.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/splash_screen.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

class NexaryxApp extends StatelessWidget {
  const NexaryxApp({
    super.key,
    required this.controller,
    this.updateController,
    this.basirahController,
    this.gamificationController,
    this.protectionController,
    this.animateAmbient = true,
    this.skipIntro = false,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BasirahController? basirahController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final bool animateAmbient;
  final bool skipIntro;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = NexaryxTheme.build(
          controller.skin,
          isAr: controller.isAr,
          fontStyle: controller.fontStyle,
        );
        return MaterialApp(
          title: 'CYBERELLE',
          debugShowCheckedModeBanner: false,
          locale: controller.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: controller.skin.isLight ? ThemeMode.light : ThemeMode.dark,
          theme: theme,
          darkTheme: theme,
          themeAnimationDuration: const Duration(milliseconds: 320),
          themeAnimationCurve: Curves.easeOutCubic,
          builder: (context, child) => AmbientMotionScope(
            enabled: animateAmbient,
            child: child ?? const SizedBox.shrink(),
          ),
          home: skipIntro
              ? AppShell(
                  controller: controller,
                  updateController: updateController,
                  basirahController: basirahController,
                  gamificationController: gamificationController,
                  protectionController: protectionController,
                )
              : SplashScreen(
                  controller: controller,
                  updateController: updateController,
                  basirahController: basirahController,
                  gamificationController: gamificationController,
                  protectionController: protectionController,
                ),
        );
      },
    );
  }
}
