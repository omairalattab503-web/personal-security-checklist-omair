import 'package:cloud_firestore/cloud_firestore.dart';

import 'cloud_sync_gateway.dart';
import 'cloud_sync_models.dart';

/// Production Cloud Firestore implementation of [CloudSyncGateway] targeting
/// strictly the 4 approved fixed per-user documents (zero list queries, zero
/// Tier 1 data, Spark-efficient).
///
/// Exact paths:
/// - `/users/{uid}`
/// - `/users/{uid}/private/preferences`
/// - `/users/{uid}/private/learning`
/// - `/users/{uid}/private/gamification`
class FirestoreUserRepository implements CloudSyncGateway {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _profileRef(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _prefsRef(String uid) =>
      _db.collection('users').doc(uid).collection('private').doc('preferences');

  DocumentReference<Map<String, dynamic>> _learningRef(String uid) =>
      _db.collection('users').doc(uid).collection('private').doc('learning');

  DocumentReference<Map<String, dynamic>> _gamificationRef(String uid) =>
      _db.collection('users').doc(uid).collection('private').doc('gamification');

  DocumentReference<Map<String, dynamic>> _postBookmarksRef(String uid) =>
      _db.collection('users').doc(uid).collection('private').doc('post_bookmarks');

  DateTime? _toDate(Object? v) => v is Timestamp ? v.toDate().toUtc() : null;

  List<String> _toStringList(Object? v, int maxSize) {
    if (v is! List) return const [];
    final out = <String>[];
    for (final e in v) {
      if (e is String && e.isNotEmpty) {
        out.add(e);
        if (out.length >= maxSize) break;
      }
    }
    return out;
  }

  Map<String, dynamic> _encodeProfile(
    UserProfileDoc doc, {
    required bool isCreate,
    DateTime? existingCreatedAt,
  }) {
    return <String, dynamic>{
      'schemaVersion': 1,
      'uid': doc.uid,
      'displayName': UserProfileDoc.sanitizeDisplayName(doc.displayName),
      'avatarPresetId': doc.avatarPresetId != null && doc.avatarPresetId!.length <= 40
          ? doc.avatarPresetId
          : null,
      'syncEnabled': doc.syncEnabled,
      'ageGateConfirmedAt': doc.ageGateConfirmedAt != null
          ? Timestamp.fromDate(doc.ageGateConfirmedAt!.toUtc())
          : null,
      'createdAt': isCreate
          ? FieldValue.serverTimestamp()
          : (existingCreatedAt != null
              ? Timestamp.fromDate(existingCreatedAt.toUtc())
              : FieldValue.serverTimestamp()),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastSyncAt': doc.lastSyncAt != null
          ? Timestamp.fromDate(doc.lastSyncAt!.toUtc())
          : null,
    };
  }

  Map<String, dynamic> _encodePreferences(UserPreferencesDoc doc) => {
        'schemaVersion': 1,
        'themeId': doc.themeId,
        'legacySkin': doc.legacySkin,
        'lastLightThemeId': doc.lastLightThemeId,
        'lastDarkThemeId': doc.lastDarkThemeId,
        'fontStyle': doc.fontStyle,
        'language': doc.language == 'en' ? 'en' : 'ar',
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> _encodeLearning(UserLearningDoc doc) => {
        'schemaVersion': 1,
        'completedLessonIds':
            doc.completedLessonIds.take(UserLearningDoc.maxStandardList).toList(),
        'ignoredLessonIds':
            doc.ignoredLessonIds.take(UserLearningDoc.maxStandardList).toList(),
        'viewedLessonIds':
            doc.viewedLessonIds.take(UserLearningDoc.maxStandardList).toList(),
        'bookmarkedIds':
            doc.bookmarkedIds.take(UserLearningDoc.maxStandardList).toList(),
        'readStoryIds':
            doc.readStoryIds.take(UserLearningDoc.maxStoriesList).toList(),
        'threatBookmarkedIds':
            doc.threatBookmarkedIds.take(UserLearningDoc.maxThreatBookmarks).toList(),
        'threatReadIds':
            doc.threatReadIds.take(UserLearningDoc.maxStandardList).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> _encodeGamification(UserGamificationDoc doc) => {
        'schemaVersion': 1,
        'totalXp': doc.totalXp.clamp(0, UserGamificationDoc.maxXp),
        'awardedEventIds':
            doc.awardedEventIds.take(UserGamificationDoc.maxEventIds).toList(),
        'recentTransactions':
            doc.recentTransactions.take(UserGamificationDoc.maxTransactions).toList(),
        'achievements': Map<String, dynamic>.fromEntries(
          doc.achievements.entries.take(UserGamificationDoc.maxAchievements),
        ),
        'dailyResults': Map<String, dynamic>.fromEntries(
          doc.dailyResults.entries.take(UserGamificationDoc.maxDailyResults),
        ),
        'lastLessonId': doc.lastLessonId != null && doc.lastLessonId!.length <= 100
            ? doc.lastLessonId
            : null,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  @override
  bool get isAvailable => true;

  @override
  Future<CloudAccountBundle> fetchAccountBundle(String uid) async {
    final snaps = await Future.wait([
      _profileRef(uid).get(),
      _prefsRef(uid).get(),
      _learningRef(uid).get(),
      _gamificationRef(uid).get(),
    ]);

    UserProfileDoc? profile;
    final pData = snaps[0].data();
    if (pData != null) {
      profile = UserProfileDoc(
        schemaVersion: pData['schemaVersion'] is int ? pData['schemaVersion'] as int : 1,
        uid: (pData['uid'] ?? uid).toString(),
        displayName: (pData['displayName'] ?? '').toString(),
        avatarPresetId: pData['avatarPresetId'] as String?,
        syncEnabled: pData['syncEnabled'] == true,
        ageGateConfirmedAt: _toDate(pData['ageGateConfirmedAt']),
        createdAt: _toDate(pData['createdAt']),
        updatedAt: _toDate(pData['updatedAt']),
        lastSyncAt: _toDate(pData['lastSyncAt']),
      );
    }

    UserPreferencesDoc? preferences;
    final prData = snaps[1].data();
    if (prData != null) {
      preferences = UserPreferencesDoc(
        schemaVersion: prData['schemaVersion'] is int ? prData['schemaVersion'] as int : 1,
        themeId: (prData['themeId'] ?? 'instaLight').toString(),
        legacySkin: (prData['legacySkin'] ?? 'instaLight').toString(),
        lastLightThemeId: (prData['lastLightThemeId'] ?? 'instaLight').toString(),
        lastDarkThemeId: (prData['lastDarkThemeId'] ?? 'instaDark').toString(),
        fontStyle: (prData['fontStyle'] ?? 'editorial').toString(),
        language: prData['language'] == 'en' ? 'en' : 'ar',
        updatedAt: _toDate(prData['updatedAt']),
      );
    }

    UserLearningDoc? learning;
    final lData = snaps[2].data();
    if (lData != null) {
      learning = UserLearningDoc(
        schemaVersion: lData['schemaVersion'] is int ? lData['schemaVersion'] as int : 1,
        completedLessonIds: _toStringList(lData['completedLessonIds'], UserLearningDoc.maxStandardList),
        ignoredLessonIds: _toStringList(lData['ignoredLessonIds'], UserLearningDoc.maxStandardList),
        viewedLessonIds: _toStringList(lData['viewedLessonIds'], UserLearningDoc.maxStandardList),
        bookmarkedIds: _toStringList(lData['bookmarkedIds'], UserLearningDoc.maxStandardList),
        readStoryIds: _toStringList(lData['readStoryIds'], UserLearningDoc.maxStoriesList),
        threatBookmarkedIds: _toStringList(lData['threatBookmarkedIds'], UserLearningDoc.maxThreatBookmarks),
        threatReadIds: _toStringList(lData['threatReadIds'], UserLearningDoc.maxStandardList),
        updatedAt: _toDate(lData['updatedAt']),
      );
    }

    UserGamificationDoc? gamification;
    final gData = snaps[3].data();
    if (gData != null) {
      final rawTx = gData['recentTransactions'];
      final txList = <Map<String, dynamic>>[];
      if (rawTx is List) {
        for (final entry in rawTx) {
          if (entry is Map) {
            txList.add(Map<String, dynamic>.from(entry));
            if (txList.length >= UserGamificationDoc.maxTransactions) break;
          }
        }
      }
      final rawAch = gData['achievements'];
      final achMap = <String, Map<String, dynamic>>{};
      if (rawAch is Map) {
        for (final entry in rawAch.entries) {
          if (entry.value is Map) {
            achMap[entry.key.toString()] = Map<String, dynamic>.from(entry.value as Map);
            if (achMap.length >= UserGamificationDoc.maxAchievements) break;
          }
        }
      }
      final rawDaily = gData['dailyResults'];
      final dailyMap = <String, Map<String, dynamic>>{};
      if (rawDaily is Map) {
        for (final entry in rawDaily.entries) {
          if (entry.value is Map) {
            dailyMap[entry.key.toString()] = Map<String, dynamic>.from(entry.value as Map);
            if (dailyMap.length >= UserGamificationDoc.maxDailyResults) break;
          }
        }
      }
      gamification = UserGamificationDoc(
        schemaVersion: gData['schemaVersion'] is int ? gData['schemaVersion'] as int : 1,
        totalXp: gData['totalXp'] is int ? gData['totalXp'] as int : 0,
        awardedEventIds: _toStringList(gData['awardedEventIds'], UserGamificationDoc.maxEventIds),
        recentTransactions: txList,
        achievements: achMap,
        dailyResults: dailyMap,
        lastLessonId: gData['lastLessonId'] as String?,
        updatedAt: _toDate(gData['updatedAt']),
      );
    }

    return CloudAccountBundle(
      profile: profile,
      preferences: preferences,
      learning: learning,
      gamification: gamification,
    );
  }

  @override
  Future<void> writeProfile(UserProfileDoc profile, {required bool isCreate}) async {
    if (!isCreate && profile.createdAt == null) {
      await _profileRef(profile.uid).update({
        'schemaVersion': 1,
        'uid': profile.uid,
        'displayName': UserProfileDoc.sanitizeDisplayName(profile.displayName),
        'avatarPresetId':
            profile.avatarPresetId != null && profile.avatarPresetId!.length <= 40
                ? profile.avatarPresetId
                : null,
        'syncEnabled': profile.syncEnabled,
        if (profile.ageGateConfirmedAt != null)
          'ageGateConfirmedAt':
              Timestamp.fromDate(profile.ageGateConfirmedAt!.toUtc()),
        'updatedAt': FieldValue.serverTimestamp(),
        if (profile.lastSyncAt != null)
          'lastSyncAt': Timestamp.fromDate(profile.lastSyncAt!.toUtc()),
      });
      return;
    }
    await _profileRef(profile.uid).set(
      _encodeProfile(
        profile,
        isCreate: isCreate,
        existingCreatedAt: profile.createdAt,
      ),
    );
  }

  @override
  Future<void> writePreferences(String uid, UserPreferencesDoc prefs) async {
    await _prefsRef(uid).set(_encodePreferences(prefs));
  }

  @override
  Future<void> writeLearning(String uid, UserLearningDoc learning) async {
    await _learningRef(uid).set(_encodeLearning(learning));
  }

  @override
  Future<void> writeGamification(String uid, UserGamificationDoc gamification) async {
    await _gamificationRef(uid).set(_encodeGamification(gamification));
  }

  @override
  Future<void> writeFullBundleAtomic({
    required UserProfileDoc profile,
    required bool isCreateProfile,
    UserPreferencesDoc? preferences,
    UserLearningDoc? learning,
    UserGamificationDoc? gamification,
  }) async {
    final batch = _db.batch();
    batch.set(
      _profileRef(profile.uid),
      _encodeProfile(
        profile,
        isCreate: isCreateProfile,
        existingCreatedAt: profile.createdAt,
      ),
    );
    if (preferences != null) {
      batch.set(_prefsRef(profile.uid), _encodePreferences(preferences));
    }
    if (learning != null) {
      batch.set(_learningRef(profile.uid), _encodeLearning(learning));
    }
    if (gamification != null) {
      batch.set(_gamificationRef(profile.uid), _encodeGamification(gamification));
    }
    await batch.commit();
  }

  @override
  Future<void> deleteAllUserDocuments(String uid) async {
    final batch = _db.batch();
    batch.delete(_prefsRef(uid));
    batch.delete(_learningRef(uid));
    batch.delete(_gamificationRef(uid));
    batch.delete(_postBookmarksRef(uid));
    batch.delete(_profileRef(uid));
    await batch.commit();
  }

  @override
  Future<void> clearLocalCache() async {
    try {
      await _db.terminate();
      await _db.clearPersistence();
    } catch (_) {
      // Safe fallback when persistence is disabled or already terminated.
    }
  }
}
