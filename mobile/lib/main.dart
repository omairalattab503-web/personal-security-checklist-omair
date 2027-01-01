import 'package:flutter/material.dart';

import 'app.dart';
import 'data/models/bundle_models.dart';
import 'data/repositories/content_repository.dart';
import 'data/repositories/progress_repository.dart';
import 'features/basirah/basirah_controller.dart';
import 'features/gamification/gamification_controller.dart';
import 'features/protection/protection_controller.dart';
import 'features/threat_intel/threat_radar_controller.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final contentRepo = ContentRepository();
  final progressRepo = ProgressRepository();

  final NexaryxBundle bundle = await contentRepo.loadBundle();
  final stories = await contentRepo.loadStories();
  final ProgressSnapshot initialState = await progressRepo.load();

  final controller = AppController(
    bundle: bundle,
    repository: progressRepo,
    initialState: initialState,
    stories: stories,
  );

  final basirahController = BasirahController(appController: controller);
  await basirahController.init();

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
    updateController: updateController,
    basirahController: basirahController,
    gamificationController: gamificationController,
    protectionController: protectionController,
    threatRadarController: threatRadarController,
  ));

  // Automatically checks for content & signed APK updates immediately on launch
  // and whenever internet connectivity returns.
  updateController.start();
}
