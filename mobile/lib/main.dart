import 'package:flutter/material.dart';

import 'app.dart';
import 'core/security/keychain_install_guard.dart';
import 'core/security/screen_security_service.dart';
import 'core/theme/cyberelle_theme_registry.dart';
import 'core/theme/nexaryx_colors.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/theme_repository.dart';
import 'data/models/bundle_models.dart';
import 'data/repositories/content_repository.dart';
import 'data/repositories/progress_repository.dart';
import 'features/basirah/basirah_controller.dart';
import 'features/basirah/basirah_intelligence_controller.dart';
import 'features/gamification/gamification_controller.dart';
import 'features/protection/protection_controller.dart';
import 'features/threat_intel/threat_radar_controller.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Remove orphaned app-owned iOS Keychain items on fresh install only
  // (never wipes upgraded/restored installs or unrelated Keychain entries).
  await KeychainInstallGuard().ensureInitialized();

  final contentRepo = ContentRepository();
  final progressRepo = ProgressRepository();

  final NexaryxBundle bundle = await contentRepo.loadBundle();
  final stories = await contentRepo.loadStories();
  final ProgressSnapshot initialState = await progressRepo.load();

  final themeRepo = ThemeRepository();
  final themeSnap = await themeRepo.load();
  final themeController = ThemeController(
    repository: themeRepo,
    initialThemeId: CyberelleThemeRegistry.resolveId(
      themeSnap.themeIdRaw ?? initialState.skin,
      fallbackThemeMode: themeSnap.themeModeRaw,
    ),
    initialFontStyle: NexaryxFontStyle.fromName(themeSnap.fontStyleRaw),
    initialIsAr: themeSnap.languageRaw != 'en',
    initialLastLightThemeId:
        CyberelleThemeRegistry.tryParseId(themeSnap.lastLightThemeIdRaw),
    initialLastDarkThemeId:
        CyberelleThemeRegistry.tryParseId(themeSnap.lastDarkThemeIdRaw),
  );

  final controller = AppController(
    bundle: bundle,
    repository: progressRepo,
    initialState: initialState,
    stories: stories,
    themeController: themeController,
  );

  final screenSecurityController = ScreenSecurityController();

  final basirahController = BasirahController(appController: controller);
  await basirahController.init();

  final basirahIntelligenceController = BasirahIntelligenceController(
    basirahController: basirahController,
  );
  await basirahIntelligenceController.init();

  final gamificationController = GamificationController(appController: controller);
  await gamificationController.init();

  final protectionController = ProtectionController(appController: controller);
  await protectionController.init();

  final threatRadarController = ThreatRadarController();
  await threatRadarController.init();

  final updateController = UpdateController(
    appController: controller,
    contentRepository: contentRepo,
  );

  runApp(NexaryxApp(
    controller: controller,
    themeController: themeController,
    updateController: updateController,
    screenSecurityController: screenSecurityController,
    basirahController: basirahController,
    basirahIntelligenceController: basirahIntelligenceController,
    gamificationController: gamificationController,
    protectionController: protectionController,
    threatRadarController: threatRadarController,
  ));

  // Automatically checks for content & (on direct builds) signed APK updates.
  updateController.start();
}
