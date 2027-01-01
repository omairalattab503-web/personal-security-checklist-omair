import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/security/screen_security_service.dart';
import 'core/theme/nexaryx_theme.dart';
import 'core/widgets/animated_ui.dart';
import 'features/basirah/basirah_controller.dart';
import 'features/basirah/basirah_intelligence_controller.dart';
import 'features/biometric/app_security_gate.dart';
import 'features/biometric/biometric_auth_controller.dart';
import 'features/gamification/gamification_controller.dart';
import 'features/protection/protection_controller.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/splash_screen.dart';
import 'features/threat_intel/threat_radar_controller.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

class NexaryxApp extends StatelessWidget {
  const NexaryxApp({
    super.key,
    required this.controller,
    this.updateController,
    this.biometricGateway,
    this.screenSecurityController,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.animateAmbient = true,
    this.skipIntro = false,
    this.relockGraceDuration = const Duration(seconds: 30),
    this.autoPromptOnRelock = true,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final ScreenSecurityController? screenSecurityController;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final bool animateAmbient;
  final bool skipIntro;
  final Duration relockGraceDuration;
  final bool autoPromptOnRelock;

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
            child: AppSecurityGate(
              controller: controller,
              screenSecurityController: screenSecurityController,
              biometricGateway: biometricGateway,
              updateController: updateController,
              basirahController: basirahController,
              basirahIntelligenceController: basirahIntelligenceController,
              gamificationController: gamificationController,
              protectionController: protectionController,
              threatRadarController: threatRadarController,
              relockGraceDuration: relockGraceDuration,
              autoPromptOnLock: autoPromptOnRelock,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: skipIntro
              ? AppShell(
                  controller: controller,
                  updateController: updateController,
                  biometricGateway: biometricGateway,
                  basirahController: basirahController,
                  basirahIntelligenceController: basirahIntelligenceController,
                  gamificationController: gamificationController,
                  protectionController: protectionController,
                  threatRadarController: threatRadarController,
                )
              : SplashScreen(
                  controller: controller,
                  updateController: updateController,
                  biometricGateway: biometricGateway,
                  basirahController: basirahController,
                  basirahIntelligenceController: basirahIntelligenceController,
                  gamificationController: gamificationController,
                  protectionController: protectionController,
                  threatRadarController: threatRadarController,
                ),
        );
      },
    );
  }
}
