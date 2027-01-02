import 'package:flutter/material.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../state/app_controller.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_screen.dart';
import '../gamification/gamification_controller.dart';
import '../gamification/gamification_models.dart';
import '../gamification/gamification_repository.dart';
import '../notifications/notification_controller.dart';
import '../publishing/dynamic_posts_controller.dart';
import '../sync/cloud_sync_models.dart';
import '../sync/sync_controller.dart';
import '../threat_intel/threat_radar_controller.dart';
import 'account_center_screen.dart';
import 'account_scope_manager.dart';
import 'migration_preview_sheet.dart';
import 'migration_service.dart';

/// Coordinates Phase 02 Account Lifecycle cleanly without coupling Firebase
/// into Tier 1 modules (`BASIRAH`, `Cyber SOS`, `Protection`, `core/security`).
class AccountCoordinator {
  AccountCoordinator({
    required this.authController,
    required this.syncController,
    required this.appController,
    required this.scopeManager,
    this.gamificationController,
    this.threatRadarController,
    this.dynamicPostsController,
    this.notificationController,
    this.onWipeTier1Local,
  }) : migrationService = AccountMigrationService(
          scopeManager: scopeManager,
          syncGateway: syncController.gateway,
        ) {
    _bindSyncHooks();
  }

  final AuthController authController;
  final SyncController syncController;
  final AppController appController;
  final AccountScopeManager scopeManager;
  final GamificationController? gamificationController;
  final ThreatRadarController? threatRadarController;
  final DynamicPostsController? dynamicPostsController;
  final NotificationController? notificationController;
  final Future<void> Function()? onWipeTier1Local;
  final AccountMigrationService migrationService;

  void _bindSyncHooks() {
    syncController.bindLocalReaders(
      readProfile: (uid, syncEnabled) async => UserProfileDoc(
        uid: uid,
        displayName: appController.displayName,
        avatarPresetId: appController.avatarPresetId,
        syncEnabled: syncEnabled,
        updatedAt: DateTime.now().toUtc(),
      ),
      readPreferences: () async {
        final tc = appController.themeController;
        return UserPreferencesDoc.fromTheme(
          themeId: tc.themeId,
          lastLightThemeId: tc.lastLightThemeId,
          lastDarkThemeId: tc.lastDarkThemeId,
          fontStyle: tc.fontStyle,
          isAr: tc.isAr,
          updatedAt: DateTime.now().toUtc(),
        );
      },
      readLearning: () async => _buildLearningDoc(),
      readGamification: () async => _buildGamificationDoc(),
    );

    appController.onLearningChanged = syncController.markLearningDirty;
    appController.themeController.onPreferencesChanged =
        syncController.markPreferencesDirty;
    gamificationController?.onGamificationChanged =
        syncController.markGamificationDirty;
    threatRadarController?.onUserThreatStateChanged =
        syncController.markLearningDirty;
  }

  UserPreferencesDoc _buildPreferencesDoc() {
    final tc = appController.themeController;
    return UserPreferencesDoc.fromTheme(
      themeId: tc.themeId,
      lastLightThemeId: tc.lastLightThemeId,
      lastDarkThemeId: tc.lastDarkThemeId,
      fontStyle: tc.fontStyle,
      isAr: tc.isAr,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  UserLearningDoc _buildLearningDoc() {
    return UserLearningDoc(
      completedLessonIds: appController.completedMap.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList()
        ..sort(),
      ignoredLessonIds: appController.ignoredMap.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList()
        ..sort(),
      viewedLessonIds: appController.viewedItems.toList()..sort(),
      bookmarkedIds: appController.bookmarks.toList()..sort(),
      readStoryIds: appController.readStories.toList()..sort(),
      threatBookmarkedIds:
          (threatRadarController?.bookmarkedIds.toList() ?? <String>[])..sort(),
      threatReadIds:
          (threatRadarController?.readIds.toList() ?? <String>[])..sort(),
    );
  }

  UserGamificationDoc _buildGamificationDoc() {
    final gc = gamificationController;
    if (gc == null) return const UserGamificationDoc();
    final snap = gc.exportSnapshot();
    return UserGamificationDoc(
      totalXp: snap.totalXp,
      awardedEventIds: snap.awardedEventIds.toList()..sort(),
      recentTransactions: [
        for (final tx in snap.transactions.take(UserGamificationDoc.maxTransactions))
          tx.toJson(),
      ],
      achievements: {
        for (final e in snap.achievements.entries) e.key: e.value.toJson(),
      },
      dailyResults: {
        for (final e in snap.dailyResults.entries) e.key: e.value.toJson(),
      },
      lastLessonId: snap.lastLessonId,
    );
  }

  GuestMigrationSummary buildGuestSummary() {
    final gc = gamificationController;
    final snap = gc?.exportSnapshot();
    return GuestMigrationSummary(
      completedLessons: appController.overallStats.done,
      bookmarks: appController.bookmarks.length,
      readStories: appController.readStories.length,
      totalXp: snap?.totalXp ?? 0,
      achievements: snap?.achievements.length ?? 0,
      threatBookmarks: threatRadarController?.bookmarkedIds.length ?? 0,
      themeId: appController.themeId.name,
      language: appController.isAr ? 'ar' : 'en',
    );
  }

  Future<void> _applyBundleToScope(String uid, CloudAccountBundle bundle) async {
    final prefix = AccountScopeManager.prefixForUid(uid);
    if (bundle.learning != null) {
      await appController.applySyncedLearning(
        completedLessonIds: bundle.learning!.completedLessonIds,
        ignoredLessonIds: bundle.learning!.ignoredLessonIds,
        viewedLessonIds: bundle.learning!.viewedLessonIds,
        bookmarkedIds: bundle.learning!.bookmarkedIds,
        readStoryIds: bundle.learning!.readStoryIds,
        displayName: bundle.profile?.displayName.isNotEmpty == true
            ? bundle.profile!.displayName
            : null,
        avatarPresetId: bundle.profile?.avatarPresetId,
        scopePrefix: prefix,
      );
      if (threatRadarController != null) {
        await threatRadarController!.applySyncedUserState(
          bookmarkedIds: bundle.learning!.threatBookmarkedIds.toSet(),
          readIds: bundle.learning!.threatReadIds.toSet(),
          scopePrefix: prefix,
        );
      }
    } else {
      await appController.reloadFromScope(prefix);
      await threatRadarController?.reloadFromScope(prefix);
    }

    if (bundle.preferences != null) {
      final pr = bundle.preferences!;
      final resolved = CyberelleThemeRegistry.tryParseId(pr.themeId) ??
          CyberelleThemeRegistry.tryParseId(pr.legacySkin) ??
          CyberelleThemeId.instaLight;
      appController.themeController.setScopePrefix(prefix);
      await appController.themeController.applyImportedAppearance(
        isAr: pr.language != 'en',
        themeId: resolved,
        fontStyle: NexaryxFontStyle.fromName(pr.fontStyle),
      );
    }

    if (bundle.gamification != null && gamificationController != null) {
      final g = bundle.gamification!;
      await gamificationController!.applySyncedSnapshot(
        GamificationSnapshot(
          totalXp: g.totalXp,
          awardedEventIds: g.awardedEventIds.toSet(),
          transactions: [
            for (final raw in g.recentTransactions) XpTransaction.fromJson(raw),
          ],
          achievements: {
            for (final e in g.achievements.entries)
              e.key: UserAchievement.fromJson(e.value),
          },
          dailyResults: {
            for (final e in g.dailyResults.entries)
              e.key: DailyChallengeResult.fromJson(e.value),
          },
          lastLessonId: g.lastLessonId,
        ),
        scopePrefix: prefix,
        triggerSyncCallback: false,
      );
    } else {
      await gamificationController?.reloadFromScope(prefix);
    }
  }

  /// Opens `AuthScreen` and, on success, presents the transparent Migration
  /// Preview sheet before uploading ANY local Tier 2 progress.
  Future<void> openAuthFlow(BuildContext context, {bool initialSignUp = false}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (authCtx) => AuthScreen(
          authController: authController,
          strings: appController.strings,
          isAr: appController.isAr,
          initialSignUp: initialSignUp,
          onAuthenticated: (user, ageGateConfirmed) async {
            final needsPreview = await migrationService.needsMigrationPreview(user.uid);
            if (!authCtx.mounted) return;
            if (!needsPreview) {
              final prefix = AccountScopeManager.prefixForUid(user.uid);
              await scopeManager.setActiveScope(AccountScopeManager.scopeIdForUid(user.uid));
              await appController.reloadFromScope(prefix);
              await gamificationController?.reloadFromScope(prefix);
              await threatRadarController?.reloadFromScope(prefix);
              try {
                final remote = await syncController.gateway.fetchAccountBundle(user.uid);
                final syncEnabled = remote.profile?.syncEnabled ?? false;
                syncController.configureSession(
                  uid: user.uid,
                  syncEnabled: syncEnabled,
                  lastSyncedAt: remote.profile?.lastSyncAt,
                );
                await dynamicPostsController?.reloadForAccountScope(
                  prefix,
                  uid: user.uid,
                  syncEnabled: syncEnabled,
                );
                await notificationController?.reloadForAccountScope(
                  prefix,
                  isAr: appController.isAr,
                );
              } catch (_) {
                syncController.configureSession(uid: user.uid, syncEnabled: false);
                await dynamicPostsController?.reloadForAccountScope(
                  prefix,
                  uid: user.uid,
                  syncEnabled: false,
                );
                await notificationController?.reloadForAccountScope(
                  prefix,
                  isAr: appController.isAr,
                );
              }
              if (authCtx.mounted) Navigator.of(authCtx).pop(true);
              return;
            }

            // Capture Guest Tier 2 snapshot BEFORE switching scopes.
            final summary = buildGuestSummary();
            final guestPrefs = _buildPreferencesDoc();
            final guestLearning = _buildLearningDoc();
            final guestGamification = _buildGamificationDoc();

            var showFailure = false;
            while (authCtx.mounted) {
              final choice = await showMigrationPreviewSheet(
                context: authCtx,
                strings: appController.strings,
                summary: summary,
                showFailureBanner: showFailure,
              );
              if (choice == null) {
                // Dismissed without choosing -> sign back out safely into Guest Mode.
                await authController.signOut();
                return;
              }
              final res = await migrationService.execute(
                uid: user.uid,
                displayName: user.displayName.isNotEmpty
                    ? user.displayName
                    : appController.displayName,
                choice: choice,
                guestPreferences: guestPrefs,
                guestLearning: guestLearning,
                guestGamification: guestGamification,
                ageGateConfirmed: ageGateConfirmed,
                applyToAccountScope: (bundle) => _applyBundleToScope(user.uid, bundle),
              );
              if (res.ok) {
                syncController.configureSession(
                  uid: user.uid,
                  syncEnabled: res.syncEnabled,
                  lastSyncedAt: res.appliedBundle?.profile?.lastSyncAt,
                );
                await dynamicPostsController?.reloadForAccountScope(
                  AccountScopeManager.prefixForUid(user.uid),
                  uid: user.uid,
                  syncEnabled: res.syncEnabled,
                );
                await notificationController?.reloadForAccountScope(
                  AccountScopeManager.prefixForUid(user.uid),
                  isAr: appController.isAr,
                );
                if (authCtx.mounted) Navigator.of(authCtx).pop(true);
                return;
              }
              showFailure = true;
            }
          },
        ),
      ),
    );
  }

  /// Opens the Account Center for signed-in users.
  Future<void> openAccountCenter(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AccountCenterScreen(
          authController: authController,
          syncController: syncController,
          strings: appController.strings,
          onExportBackupJson: () => appController.exportBackupJson(
            gamification: gamificationController?.exportBackupMap(),
            threatBookmarks: threatRadarController?.bookmarkedIds,
            threatReadIds: threatRadarController?.readIds,
          ),
          onUpdateDisplayName: (name) async {
            await appController.setDisplayName(name);
            await authController.updateDisplayName(name);
            syncController.markLearningDirty();
          },
          onLogout: ({required bool wipeTier1}) async {
            final uid = authController.currentUser?.uid;
            await syncController.flushPending();
            await syncController.detachAndClearCache();
            if (uid != null) {
              await scopeManager.wipeAccountScope(uid);
            }
            await authController.signOut();
            await scopeManager.setActiveScope(AccountScopeManager.guestScope);
            await appController.reloadFromScope('');
            await gamificationController?.reloadFromScope('');
            await threatRadarController?.reloadFromScope('');
            await dynamicPostsController?.reloadForAccountScope('');
            await notificationController?.reloadForAccountScope(
              '',
              isAr: appController.isAr,
            );
            if (wipeTier1 && onWipeTier1Local != null) {
              await onWipeTier1Local!();
            }
          },
          onDeleteCloudAndLocal: (uid) async {
            try {
              await syncController.gateway.deleteAllUserDocuments(uid);
              await syncController.detachAndClearCache();
              await scopeManager.wipeAccountScope(uid);
              await scopeManager.setActiveScope(AccountScopeManager.guestScope);
              await appController.reloadFromScope('');
              await gamificationController?.reloadFromScope('');
              await threatRadarController?.reloadFromScope('');
              await dynamicPostsController?.reloadForAccountScope('');
              await notificationController?.reloadForAccountScope(
                '',
                isAr: appController.isAr,
              );
              return true;
            } catch (_) {
              return false;
            }
          },
          onWipeTier1Local: onWipeTier1Local,
        ),
      ),
    );
  }
}

/// Top-level `InheritedWidget` making [AccountCoordinator] available across
/// pushed routes (`SplashScreen` -> `Onboarding` -> `CyberGuardian` -> `AppShell`)
/// with zero prop-drilling.
class AccountScopeProvider extends InheritedWidget {
  const AccountScopeProvider({
    super.key,
    required this.coordinator,
    required super.child,
  });

  final AccountCoordinator coordinator;

  static AccountCoordinator? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AccountScopeProvider>()
        ?.coordinator;
  }

  @override
  bool updateShouldNotify(covariant AccountScopeProvider oldWidget) =>
      oldWidget.coordinator != coordinator;
}
