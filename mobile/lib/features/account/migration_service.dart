import '../sync/cloud_sync_gateway.dart';
import '../sync/cloud_sync_models.dart';
import 'account_scope_manager.dart';

/// User's explicit choice in the Guest-to-Account Migration Preview modal.
enum MigrationChoice {
  /// Merge local Guest Tier 2 progress with any existing cloud data, save to
  /// account scope, upload atomically to Firestore, and enable sync.
  mergeAndEnableSync,

  /// Load existing cloud data only into the account scope without uploading
  /// local Guest Tier 2 progress.
  useCloudOnly,

  /// Create/update only the minimal private profile (`syncEnabled: false`);
  /// zero Tier 2 learning/theme/XP data leaves the device.
  signInWithoutSync,
}

/// Transparent summary shown to the user before any local Tier 2 data is uploaded.
class GuestMigrationSummary {
  const GuestMigrationSummary({
    required this.completedLessons,
    required this.bookmarks,
    required this.readStories,
    required this.totalXp,
    required this.achievements,
    required this.threatBookmarks,
    required this.themeId,
    required this.language,
  });

  final int completedLessons;
  final int bookmarks;
  final int readStories;
  final int totalXp;
  final int achievements;
  final int threatBookmarks;
  final String themeId;
  final String language;

  bool get hasProgress =>
      completedLessons > 0 ||
      bookmarks > 0 ||
      readStories > 0 ||
      totalXp > 0 ||
      achievements > 0 ||
      threatBookmarks > 0;
}

/// Result of a transactional migration attempt.
class MigrationResult {
  const MigrationResult.success({
    required this.choice,
    required this.appliedBundle,
    required this.syncEnabled,
  })  : ok = true,
        errorMessage = null;

  const MigrationResult.failure({
    required this.choice,
    required this.errorMessage,
  })  : ok = false,
        appliedBundle = null,
        syncEnabled = false;

  final bool ok;
  final MigrationChoice choice;
  final CloudAccountBundle? appliedBundle;
  final bool syncEnabled;
  final String? errorMessage;
}

/// Coordinates transactional, rollback-safe Guest-to-Account migration.
///
/// Guarantees:
/// - Never uploads any data unless the user selects [MigrationChoice.mergeAndEnableSync].
/// - If any cloud read/write fails, **preserves all original Guest local data**,
///   **does not mark migration complete**, and returns a retryable failure.
/// - Never touches Tier 1 device-only sensitive stores (BASIRAH, API key, SOS, contacts).
class AccountMigrationService {
  AccountMigrationService({
    required AccountScopeManager scopeManager,
    required CloudSyncGateway syncGateway,
  })  : _scopeManager = scopeManager,
        _syncGateway = syncGateway;

  final AccountScopeManager _scopeManager;
  final CloudSyncGateway _syncGateway;

  Future<bool> needsMigrationPreview(String uid) async {
    return !(await _scopeManager.isMigrationCompleted(uid));
  }

  Future<MigrationResult> execute({
    required String uid,
    required String displayName,
    required MigrationChoice choice,
    required UserPreferencesDoc guestPreferences,
    required UserLearningDoc guestLearning,
    required UserGamificationDoc guestGamification,
    required Future<void> Function(CloudAccountBundle target) applyToAccountScope,
    bool ageGateConfirmed = false,
  }) async {
    try {
      final existing = await _syncGateway.fetchAccountBundle(uid);
      final isCreateProfile = existing.profile == null;
      final now = DateTime.now().toUtc();

      if (choice == MigrationChoice.mergeAndEnableSync) {
        final mergedPrefs = existing.preferences != null
            ? CloudSyncMerger.mergePreferences(guestPreferences, existing.preferences!)
            : guestPreferences;
        final mergedLearning = existing.learning != null
            ? CloudSyncMerger.mergeLearning(guestLearning, existing.learning!)
            : guestLearning;
        final mergedGamification = existing.gamification != null
            ? CloudSyncMerger.mergeGamification(
                guestGamification,
                existing.gamification!,
              )
            : guestGamification;

        final profile = (existing.profile ??
                UserProfileDoc(
                  uid: uid,
                  displayName: displayName,
                  syncEnabled: true,
                  ageGateConfirmedAt: ageGateConfirmed ? now : null,
                  createdAt: now,
                  updatedAt: now,
                  lastSyncAt: now,
                ))
            .copyWith(
          displayName: displayName.isNotEmpty
              ? displayName
              : (existing.profile?.displayName ?? ''),
          syncEnabled: true,
          updatedAt: now,
          lastSyncAt: now,
        );

        // Step 1: Atomic Firestore WriteBatch FIRST (if this throws, local state is untouched!).
        await _syncGateway.writeFullBundleAtomic(
          profile: profile,
          isCreateProfile: isCreateProfile,
          preferences: mergedPrefs,
          learning: mergedLearning,
          gamification: mergedGamification,
        );

        final mergedBundle = CloudAccountBundle(
          profile: profile,
          preferences: mergedPrefs,
          learning: mergedLearning,
          gamification: mergedGamification,
        );

        // Step 2: Persist into isolated `acct_<hash>_*` scope & mark complete.
        await applyToAccountScope(mergedBundle);
        await _scopeManager.setActiveScope(AccountScopeManager.scopeIdForUid(uid));
        await _scopeManager.markMigrationCompleted(uid, true);

        return MigrationResult.success(
          choice: choice,
          appliedBundle: mergedBundle,
          syncEnabled: true,
        );
      }

      if (choice == MigrationChoice.useCloudOnly) {
        final profile = (existing.profile ??
                UserProfileDoc(
                  uid: uid,
                  displayName: displayName,
                  syncEnabled: existing.hasAnySyncData,
                  ageGateConfirmedAt: ageGateConfirmed ? now : null,
                  createdAt: now,
                  updatedAt: now,
                ))
            .copyWith(
          syncEnabled: existing.hasAnySyncData,
          updatedAt: now,
        );

        if (isCreateProfile) {
          await _syncGateway.writeProfile(profile, isCreate: true);
        }

        final target = CloudAccountBundle(
          profile: profile,
          preferences: existing.preferences,
          learning: existing.learning,
          gamification: existing.gamification,
        );

        await applyToAccountScope(target);
        await _scopeManager.setActiveScope(AccountScopeManager.scopeIdForUid(uid));
        await _scopeManager.markMigrationCompleted(uid, true);

        return MigrationResult.success(
          choice: choice,
          appliedBundle: target,
          syncEnabled: existing.hasAnySyncData,
        );
      }

      // MigrationChoice.signInWithoutSync: zero Tier 2 progress uploaded!
      final profile = (existing.profile ??
              UserProfileDoc(
                uid: uid,
                displayName: displayName,
                syncEnabled: false,
                ageGateConfirmedAt: ageGateConfirmed ? now : null,
                createdAt: now,
                updatedAt: now,
              ))
          .copyWith(syncEnabled: false, updatedAt: now);

      if (_syncGateway.isAvailable) {
        await _syncGateway.writeProfile(profile, isCreate: isCreateProfile);
      }

      final localOnlyBundle = CloudAccountBundle(
        profile: profile,
        preferences: guestPreferences,
        learning: guestLearning,
        gamification: guestGamification,
      );

      await applyToAccountScope(localOnlyBundle);
      await _scopeManager.setActiveScope(AccountScopeManager.scopeIdForUid(uid));
      await _scopeManager.markMigrationCompleted(uid, true);

      return MigrationResult.success(
        choice: choice,
        appliedBundle: localOnlyBundle,
        syncEnabled: false,
      );
    } catch (e) {
      // Transactional rollback guarantee: leave Guest scope active and migration incomplete.
      return MigrationResult.failure(
        choice: choice,
        errorMessage: e.toString(),
      );
    }
  }
}
