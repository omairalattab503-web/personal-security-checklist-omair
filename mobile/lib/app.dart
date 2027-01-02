import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/security/screen_security_service.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/animated_ui.dart';
import 'features/account/account_coordinator.dart';
import 'features/basirah/basirah_controller.dart';
import 'features/basirah/basirah_intelligence_controller.dart';
import 'features/biometric/app_security_gate.dart';
import 'features/biometric/biometric_auth_controller.dart';
import 'features/gamification/gamification_controller.dart';
import 'features/notifications/notification_controller.dart';
import 'features/notifications/notification_scope.dart';
import 'features/protection/protection_controller.dart';
import 'features/publishing/dynamic_posts_controller.dart';
import 'features/publishing/dynamic_posts_scope.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/splash_screen.dart';
import 'features/threat_intel/threat_radar_controller.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

class NexaryxApp extends StatelessWidget {
  const NexaryxApp({
    super.key,
    required this.controller,
    this.themeController,
    this.updateController,
    this.biometricGateway,
    this.screenSecurityController,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.accountCoordinator,
    this.dynamicPostsController,
    this.notificationController,
    this.animateAmbient = true,
    this.skipIntro = false,
    this.relockGraceDuration = const Duration(seconds: 30),
    this.autoPromptOnRelock = true,
    this.onMaterialAppBuild,
  });

  final AppController controller;
  final ThemeController? themeController;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final ScreenSecurityController? screenSecurityController;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final AccountCoordinator? accountCoordinator;
  final DynamicPostsController? dynamicPostsController;
  final NotificationController? notificationController;
  final bool animateAmbient;
  final bool skipIntro;
  final Duration relockGraceDuration;
  final bool autoPromptOnRelock;
  /// Optional instrumentation callback strictly for rebuild-isolation tests.
  final VoidCallback? onMaterialAppBuild;

  @override
  Widget build(BuildContext context) {
    final tc = themeController ?? controller.themeController;
    // Listen STRICTLY to ThemeController so checklist/XP/bookmark/profile
    // mutations never trigger unnecessary MaterialApp rebuilds.
    return ListenableBuilder(
      listenable: tc,
      builder: (context, _) {
        onMaterialAppBuild?.call();
        final theme = tc.activeThemeData;
        final overlayStyle = tc.systemOverlayStyle;
        return MaterialApp(
          title: 'CYBERELLE',
          debugShowCheckedModeBanner: false,
          locale: tc.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: tc.themeMode,
          theme: theme,
          darkTheme: theme,
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: Curves.easeOutCubic,
          builder: (context, child) {
            Widget content = AmbientMotionScope(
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
            );
            if (accountCoordinator != null) {
              content = AccountScopeProvider(
                coordinator: accountCoordinator!,
                child: content,
              );
            }
            if (dynamicPostsController != null) {
              content = DynamicPostsScope(
                controller: dynamicPostsController!,
                child: content,
              );
            }
            if (notificationController != null) {
              content = NotificationScope(
                controller: notificationController!,
                child: content,
              );
            }
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: content,
            );
          },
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
