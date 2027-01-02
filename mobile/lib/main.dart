import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/security/keychain_install_guard.dart';
import 'core/security/screen_security_service.dart';
import 'core/theme/cyberelle_theme_registry.dart';
import 'core/theme/nexaryx_colors.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/theme_repository.dart';
import 'data/models/bundle_models.dart';
import 'data/repositories/content_repository.dart';
import 'data/repositories/progress_repository.dart';
import 'features/account/account_coordinator.dart';
import 'features/account/account_scope_manager.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_gateway.dart';
import 'features/auth/firebase_auth_gateway.dart';
import 'features/basirah/basirah_controller.dart';
import 'features/basirah/basirah_intelligence_controller.dart';
import 'features/gamification/gamification_controller.dart';
import 'features/gamification/gamification_repository.dart';
import 'features/notifications/notification_controller.dart';
import 'features/notifications/notification_inbox_repository.dart';
import 'features/notifications/push_messaging_gateway.dart';
import 'features/protection/protection_controller.dart';
import 'features/publishing/cloudinary_media_service.dart';
import 'features/publishing/dynamic_posts_controller.dart';
import 'features/publishing/post_bookmarks_repository.dart';
import 'features/publishing/publishing_repository.dart';
import 'features/sync/cloud_sync_gateway.dart';
import 'features/sync/firestore_user_repository.dart';
import 'features/sync/sync_controller.dart';
import 'features/threat_intel/threat_content_cache.dart';
import 'features/threat_intel/threat_intelligence_repository.dart';
import 'features/threat_intel/threat_radar_controller.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Remove orphaned app-owned iOS Keychain items on fresh install only
  // (never wipes upgraded/restored installs or unrelated Keychain entries).
  await KeychainInstallGuard().ensureInitialized();

  // Initialize Firebase safely; falls back to full offline Guest Mode if unavailable.
  final firebaseReady = await FirebaseBootstrap.initialize();
  if (firebaseReady) {
    FirebaseMessaging.onBackgroundMessage(cyberelleBackgroundMessageHandler);
  }
  final AuthGateway authGateway = firebaseReady
      ? FirebaseAuthGateway(googleConfigured: true)
      : const UnconfiguredAuthGateway();
  final CloudSyncGateway syncGateway = firebaseReady
      ? FirestoreUserRepository()
      : const NoopCloudSyncGateway();

  final authController = AuthController(gateway: authGateway);
  final syncController = SyncController(gateway: syncGateway);
  final scopeManager = AccountScopeManager();

  // Determine active Tier 2 storage scope (Guest stays unprefixed for v1.0.53 upgrades).
  final activeUser = authController.currentUser;
  final activeScopePrefix = activeUser != null
      ? AccountScopeManager.prefixForUid(activeUser.uid)
      : '';
  await scopeManager.setActiveScope(
    activeUser != null
        ? AccountScopeManager.scopeIdForUid(activeUser.uid)
        : AccountScopeManager.guestScope,
  );

  final contentRepo = ContentRepository();
  final progressRepo = ProgressRepository(scopePrefix: activeScopePrefix);

  final NexaryxBundle bundle = await contentRepo.loadBundle();
  final stories = await contentRepo.loadStories();
  final ProgressSnapshot initialState = await progressRepo.load();

  final themeRepo = ThemeRepository(scopePrefix: activeScopePrefix);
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

  final gamificationController = GamificationController(
    appController: controller,
    repository: GamificationRepository(scopePrefix: activeScopePrefix),
  );
  await gamificationController.init();

  final protectionController = ProtectionController(appController: controller);
  await protectionController.init();

  final threatRadarController = ThreatRadarController(
    repository: ThreatIntelligenceRepository(
      cache: ThreatContentCache(scopePrefix: activeScopePrefix),
    ),
  );
  await threatRadarController.init();

  final dynamicPostsController = DynamicPostsController(
    gateway: firebaseReady
        ? FirestorePublishingRepository()
        : const NoopPublishingGateway(),
    privateMediaGateway: firebaseReady
        ? CloudFunctionsPrivateMediaGateway()
        : const NoopPrivateMediaGateway(),
    bookmarksRepository: PostBookmarksRepository(
      scopePrefix: activeScopePrefix,
      cloudGateway: firebaseReady
          ? FirestorePostBookmarksGateway()
          : const NoopPostBookmarksCloudGateway(),
    ),
  );
  // Load cached content immediately and refresh remotely without blocking startup.
  dynamicPostsController.init(fetchRemote: firebaseReady);

  final notificationController = NotificationController(
    messagingGateway: firebaseReady
        ? FirebasePushMessagingGateway()
        : const NoopPushMessagingGateway(),
    inboxGateway: firebaseReady
        ? FirestoreNotificationInboxGateway()
        : const NoopNotificationInboxGateway(),
    initialScopePrefix: activeScopePrefix,
  );
  // Loads saved preferences & checks permission WITHOUT prompting at launch.
  notificationController.init(
    isAr: themeController.isAr,
    fetchRemote: firebaseReady,
  );

  final accountCoordinator = AccountCoordinator(
    authController: authController,
    syncController: syncController,
    appController: controller,
    scopeManager: scopeManager,
    gamificationController: gamificationController,
    threatRadarController: threatRadarController,
    dynamicPostsController: dynamicPostsController,
    notificationController: notificationController,
    onWipeTier1Local: () async {
      await basirahController.clearAllConversations();
      await basirahController.removeApiKey();
      await basirahIntelligenceController.clearHistory();
      await protectionController.deleteTrustedContact();
      await protectionController.deleteAllIncidentData();
    },
  );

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
    accountCoordinator: accountCoordinator,
    dynamicPostsController: dynamicPostsController,
    notificationController: notificationController,
  ));

  // Automatically checks for content & (on direct builds) signed APK updates.
  updateController.start();
}
