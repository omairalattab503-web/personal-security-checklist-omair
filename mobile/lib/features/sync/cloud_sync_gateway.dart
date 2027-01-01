import 'cloud_sync_models.dart';

/// Testable cloud persistence gateway for CYBERELLE's 4-document Tier 2 schema.
///
/// Architectural Contract:
/// - **NEVER** accepts or stores Tier 1 data (BASIRAH chats, Gemini API keys,
///   analysis history, trusted contacts, Cyber SOS notes, protection records).
/// - All writes target strictly `/users/{uid}` and
///   `/users/{uid}/private/{preferences,learning,gamification}`.
abstract class CloudSyncGateway {
  bool get isAvailable;

  Future<CloudAccountBundle> fetchAccountBundle(String uid);

  Future<void> writeProfile(UserProfileDoc profile, {required bool isCreate});

  Future<void> writePreferences(String uid, UserPreferencesDoc prefs);

  Future<void> writeLearning(String uid, UserLearningDoc learning);

  Future<void> writeGamification(String uid, UserGamificationDoc gamification);

  /// Atomically writes all 4 documents in one Firestore `WriteBatch`
  /// (used for transactional Guest-to-Account migration).
  Future<void> writeFullBundleAtomic({
    required UserProfileDoc profile,
    required bool isCreateProfile,
    UserPreferencesDoc? preferences,
    UserLearningDoc? learning,
    UserGamificationDoc? gamification,
  });

  /// Atomically deletes all 4 fixed cloud documents for Spark self-service
  /// account deletion (must execute while the user's Auth token is valid).
  Future<void> deleteAllUserDocuments(String uid);

  /// Clears local cached Firestore documents on logout / deletion so shared
  /// devices cannot expose previous user caches.
  Future<void> clearLocalCache();
}

/// Safe no-op implementation used when Firebase is unconfigured or offline tests run.
class NoopCloudSyncGateway implements CloudSyncGateway {
  const NoopCloudSyncGateway();

  @override
  bool get isAvailable => false;

  @override
  Future<CloudAccountBundle> fetchAccountBundle(String uid) async =>
      const CloudAccountBundle();

  @override
  Future<void> writeProfile(UserProfileDoc profile, {required bool isCreate}) async {}

  @override
  Future<void> writePreferences(String uid, UserPreferencesDoc prefs) async {}

  @override
  Future<void> writeLearning(String uid, UserLearningDoc learning) async {}

  @override
  Future<void> writeGamification(String uid, UserGamificationDoc gamification) async {}

  @override
  Future<void> writeFullBundleAtomic({
    required UserProfileDoc profile,
    required bool isCreateProfile,
    UserPreferencesDoc? preferences,
    UserLearningDoc? learning,
    UserGamificationDoc? gamification,
  }) async {}

  @override
  Future<void> deleteAllUserDocuments(String uid) async {}

  @override
  Future<void> clearLocalCache() async {}
}

/// Deterministic in-memory [CloudSyncGateway] strictly for automated tests.
class InMemoryCloudSyncGateway implements CloudSyncGateway {
  InMemoryCloudSyncGateway({
    this.failNextWrite = false,
    this.failNextDelete = false,
  });

  bool failNextWrite;
  bool failNextDelete;
  bool cacheCleared = false;
  int writeBatchCount = 0;
  int deleteCount = 0;

  final Map<String, CloudAccountBundle> _store = {};

  CloudAccountBundle? peek(String uid) => _store[uid];

  void seed(String uid, CloudAccountBundle bundle) {
    _store[uid] = bundle;
  }

  void _checkWriteFailure() {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('Simulated cloud write failure');
    }
  }

  @override
  bool get isAvailable => true;

  @override
  Future<CloudAccountBundle> fetchAccountBundle(String uid) async {
    return _store[uid] ?? const CloudAccountBundle();
  }

  @override
  Future<void> writeProfile(UserProfileDoc profile, {required bool isCreate}) async {
    _checkWriteFailure();
    final cur = _store[profile.uid] ?? const CloudAccountBundle();
    _store[profile.uid] = CloudAccountBundle(
      profile: profile.copyWith(
        createdAt: isCreate ? DateTime.now().toUtc() : (cur.profile?.createdAt ?? DateTime.now().toUtc()),
        updatedAt: DateTime.now().toUtc(),
      ),
      preferences: cur.preferences,
      learning: cur.learning,
      gamification: cur.gamification,
    );
  }

  @override
  Future<void> writePreferences(String uid, UserPreferencesDoc prefs) async {
    _checkWriteFailure();
    final cur = _store[uid] ?? const CloudAccountBundle();
    _store[uid] = CloudAccountBundle(
      profile: cur.profile,
      preferences: prefs,
      learning: cur.learning,
      gamification: cur.gamification,
    );
  }

  @override
  Future<void> writeLearning(String uid, UserLearningDoc learning) async {
    _checkWriteFailure();
    final cur = _store[uid] ?? const CloudAccountBundle();
    _store[uid] = CloudAccountBundle(
      profile: cur.profile,
      preferences: cur.preferences,
      learning: learning,
      gamification: cur.gamification,
    );
  }

  @override
  Future<void> writeGamification(String uid, UserGamificationDoc gamification) async {
    _checkWriteFailure();
    final cur = _store[uid] ?? const CloudAccountBundle();
    _store[uid] = CloudAccountBundle(
      profile: cur.profile,
      preferences: cur.preferences,
      learning: cur.learning,
      gamification: gamification,
    );
  }

  @override
  Future<void> writeFullBundleAtomic({
    required UserProfileDoc profile,
    required bool isCreateProfile,
    UserPreferencesDoc? preferences,
    UserLearningDoc? learning,
    UserGamificationDoc? gamification,
  }) async {
    _checkWriteFailure();
    writeBatchCount++;
    final cur = _store[profile.uid] ?? const CloudAccountBundle();
    _store[profile.uid] = CloudAccountBundle(
      profile: profile.copyWith(
        createdAt: isCreateProfile
            ? DateTime.now().toUtc()
            : (cur.profile?.createdAt ?? DateTime.now().toUtc()),
        updatedAt: DateTime.now().toUtc(),
        lastSyncAt: DateTime.now().toUtc(),
      ),
      preferences: preferences ?? cur.preferences,
      learning: learning ?? cur.learning,
      gamification: gamification ?? cur.gamification,
    );
  }

  @override
  Future<void> deleteAllUserDocuments(String uid) async {
    if (failNextDelete) {
      failNextDelete = false;
      throw StateError('Simulated cloud delete failure');
    }
    deleteCount++;
    _store.remove(uid);
  }

  @override
  Future<void> clearLocalCache() async {
    cacheCleared = true;
  }
}
