import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../gamification/gamification_models.dart';

/// Current status of optional Tier 2 cloud synchronization.
enum SyncStatus {
  /// User is Guest or has not opted in to cloud synchronization.
  off,

  /// Synced and waiting for next local edit or manual refresh.
  idle,

  /// Currently pushing/pulling Tier 2 documents.
  syncing,

  /// Device offline; local changes remain safe and queued for retry.
  offline,

  /// Last sync attempt failed safely without discarding local data.
  error,
}

/// Doc 1: `/users/{uid}` (private pseudonymous profile — zero PII/gender/roles).
class UserProfileDoc {
  const UserProfileDoc({
    this.schemaVersion = 1,
    required this.uid,
    this.displayName = '',
    this.avatarPresetId,
    this.syncEnabled = false,
    this.ageGateConfirmedAt,
    this.createdAt,
    this.updatedAt,
    this.lastSyncAt,
  });

  final int schemaVersion;
  final String uid;
  final String displayName;
  final String? avatarPresetId;
  final bool syncEnabled;
  final DateTime? ageGateConfirmedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastSyncAt;

  static String sanitizeDisplayName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    return cleaned.length <= 60 ? cleaned : cleaned.substring(0, 60);
  }

  Map<String, dynamic> toJsonMap() => {
        'schemaVersion': schemaVersion,
        'uid': uid,
        'displayName': sanitizeDisplayName(displayName),
        'avatarPresetId': avatarPresetId != null && avatarPresetId!.length <= 40
            ? avatarPresetId
            : null,
        'syncEnabled': syncEnabled,
        if (ageGateConfirmedAt != null) 'ageGateConfirmedAt': ageGateConfirmedAt,
        if (createdAt != null) 'createdAt': createdAt,
        if (updatedAt != null) 'updatedAt': updatedAt,
        if (lastSyncAt != null) 'lastSyncAt': lastSyncAt,
      };

  UserProfileDoc copyWith({
    String? displayName,
    String? avatarPresetId,
    bool? syncEnabled,
    DateTime? ageGateConfirmedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastSyncAt,
  }) =>
      UserProfileDoc(
        schemaVersion: schemaVersion,
        uid: uid,
        displayName: displayName ?? this.displayName,
        avatarPresetId: avatarPresetId ?? this.avatarPresetId,
        syncEnabled: syncEnabled ?? this.syncEnabled,
        ageGateConfirmedAt: ageGateConfirmedAt ?? this.ageGateConfirmedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      );
}

/// Doc 2: `/users/{uid}/private/preferences`.
class UserPreferencesDoc {
  const UserPreferencesDoc({
    this.schemaVersion = 1,
    required this.themeId,
    required this.legacySkin,
    required this.lastLightThemeId,
    required this.lastDarkThemeId,
    required this.fontStyle,
    required this.language,
    this.updatedAt,
  });

  final int schemaVersion;
  final String themeId;
  final String legacySkin;
  final String lastLightThemeId;
  final String lastDarkThemeId;
  final String fontStyle;
  final String language;
  final DateTime? updatedAt;

  factory UserPreferencesDoc.fromTheme({
    required CyberelleThemeId themeId,
    required CyberelleThemeId lastLightThemeId,
    required CyberelleThemeId lastDarkThemeId,
    required NexaryxFontStyle fontStyle,
    required bool isAr,
    DateTime? updatedAt,
  }) {
    final lightSafe = CyberelleThemeRegistry.byId(lastLightThemeId).isLight
        ? lastLightThemeId
        : CyberelleThemeId.instaLight;
    final darkSafe = CyberelleThemeRegistry.byId(lastDarkThemeId).isDark
        ? lastDarkThemeId
        : CyberelleThemeId.instaDark;
    return UserPreferencesDoc(
      themeId: themeId.name,
      legacySkin: CyberelleThemeRegistry.legacySkinFallback(themeId).name,
      lastLightThemeId: lightSafe.name,
      lastDarkThemeId: darkSafe.name,
      fontStyle: fontStyle.name,
      language: isAr ? 'ar' : 'en',
      updatedAt: updatedAt,
    );
  }
}

/// Doc 3: `/users/{uid}/private/learning` (strictly Tier 2 lesson/story/bookmark IDs).
class UserLearningDoc {
  const UserLearningDoc({
    this.schemaVersion = 1,
    this.completedLessonIds = const [],
    this.ignoredLessonIds = const [],
    this.viewedLessonIds = const [],
    this.bookmarkedIds = const [],
    this.readStoryIds = const [],
    this.threatBookmarkedIds = const [],
    this.threatReadIds = const [],
    this.updatedAt,
  });

  static const int maxStandardList = 500;
  static const int maxStoriesList = 100;
  static const int maxThreatBookmarks = 200;

  final int schemaVersion;
  final List<String> completedLessonIds;
  final List<String> ignoredLessonIds;
  final List<String> viewedLessonIds;
  final List<String> bookmarkedIds;
  final List<String> readStoryIds;
  final List<String> threatBookmarkedIds;
  final List<String> threatReadIds;
  final DateTime? updatedAt;
}

/// Doc 4: `/users/{uid}/private/gamification` (strictly bounded Tier 2 XP/badges).
class UserGamificationDoc {
  const UserGamificationDoc({
    this.schemaVersion = 1,
    this.totalXp = 0,
    this.awardedEventIds = const [],
    this.recentTransactions = const [],
    this.achievements = const {},
    this.dailyResults = const {},
    this.lastLessonId,
    this.updatedAt,
  });

  static const int maxXp = 1000000;
  static const int maxEventIds = 1000;
  static const int maxTransactions = 200;
  static const int maxAchievements = 50;
  static const int maxDailyResults = 365;

  final int schemaVersion;
  final int totalXp;
  final List<String> awardedEventIds;
  final List<Map<String, dynamic>> recentTransactions;
  final Map<String, Map<String, dynamic>> achievements;
  final Map<String, Map<String, dynamic>> dailyResults;
  final String? lastLessonId;
  final DateTime? updatedAt;
}

/// Complete 4-document Tier 2 snapshot for one user account.
class CloudAccountBundle {
  const CloudAccountBundle({
    this.profile,
    this.preferences,
    this.learning,
    this.gamification,
  });

  final UserProfileDoc? profile;
  final UserPreferencesDoc? preferences;
  final UserLearningDoc? learning;
  final UserGamificationDoc? gamification;

  bool get hasAnySyncData =>
      preferences != null || learning != null || gamification != null;
}

/// Deterministic, conflict-free merge engine for Tier 2 data.
class CloudSyncMerger {
  const CloudSyncMerger._();

  static List<String> _boundedSortedUnion(
    Iterable<String> a,
    Iterable<String> b,
    int maxSize, {
    Iterable<String> exclude = const [],
  }) {
    final excluded = exclude.toSet();
    final merged = <String>{...a, ...b}..removeAll(excluded);
    final sorted = merged.where((s) => s.isNotEmpty).toList()..sort();
    return sorted.length <= maxSize ? sorted : sorted.sublist(0, maxSize);
  }

  static UserLearningDoc mergeLearning(
    UserLearningDoc local,
    UserLearningDoc remote,
  ) {
    final ignored = _boundedSortedUnion(
      local.ignoredLessonIds,
      remote.ignoredLessonIds,
      UserLearningDoc.maxStandardList,
    );
    final completed = _boundedSortedUnion(
      local.completedLessonIds,
      remote.completedLessonIds,
      UserLearningDoc.maxStandardList,
      exclude: ignored,
    );
    return UserLearningDoc(
      completedLessonIds: completed,
      ignoredLessonIds: ignored,
      viewedLessonIds: _boundedSortedUnion(
        local.viewedLessonIds,
        remote.viewedLessonIds,
        UserLearningDoc.maxStandardList,
      ),
      bookmarkedIds: _boundedSortedUnion(
        local.bookmarkedIds,
        remote.bookmarkedIds,
        UserLearningDoc.maxStandardList,
      ),
      readStoryIds: _boundedSortedUnion(
        local.readStoryIds,
        remote.readStoryIds,
        UserLearningDoc.maxStoriesList,
      ),
      threatBookmarkedIds: _boundedSortedUnion(
        local.threatBookmarkedIds,
        remote.threatBookmarkedIds,
        UserLearningDoc.maxThreatBookmarks,
      ),
      threatReadIds: _boundedSortedUnion(
        local.threatReadIds,
        remote.threatReadIds,
        UserLearningDoc.maxStandardList,
      ),
    );
  }

  static UserGamificationDoc mergeGamification(
    UserGamificationDoc local,
    UserGamificationDoc remote,
  ) {
    final events = _boundedSortedUnion(
      local.awardedEventIds,
      remote.awardedEventIds,
      UserGamificationDoc.maxEventIds,
    );

    // Deduplicate XP transactions by eventId, newest first, capped at 200.
    final txById = <String, XpTransaction>{};
    for (final raw in [...remote.recentTransactions, ...local.recentTransactions]) {
      final tx = XpTransaction.fromJson(raw);
      if (tx.eventId.isNotEmpty) txById[tx.eventId] = tx;
    }
    final sortedTx = txById.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final cappedTx = sortedTx
        .take(UserGamificationDoc.maxTransactions)
        .map((t) => t.toJson())
        .toList();

    // Union achievements keeping earliest unlock timestamp.
    final ach = <String, Map<String, dynamic>>{};
    for (final entry in {...remote.achievements, ...local.achievements}.entries) {
      final existing = remote.achievements[entry.key];
      final incoming = local.achievements[entry.key];
      if (existing != null && incoming != null) {
        final t1 = DateTime.tryParse((existing['unlockedAt'] ?? '').toString());
        final t2 = DateTime.tryParse((incoming['unlockedAt'] ?? '').toString());
        if (t1 != null && t2 != null) {
          ach[entry.key] = t1.isBefore(t2) ? existing : incoming;
        } else {
          ach[entry.key] = incoming;
        }
      } else {
        ach[entry.key] = entry.value;
      }
    }
    final cappedAch = Map<String, Map<String, dynamic>>.fromEntries(
      ach.entries.take(UserGamificationDoc.maxAchievements),
    );

    // Union daily challenge results keeping higher score.
    final daily = <String, Map<String, dynamic>>{};
    for (final key in {...remote.dailyResults.keys, ...local.dailyResults.keys}) {
      final r = remote.dailyResults[key];
      final l = local.dailyResults[key];
      if (r != null && l != null) {
        final sR = r['correct'] == true ? 1 : 0;
        final sL = l['correct'] == true ? 1 : 0;
        daily[key] = sL >= sR ? l : r;
      } else {
        daily[key] = (l ?? r)!;
      }
    }
    final dailyKeys = daily.keys.toList()..sort((a, b) => b.compareTo(a));
    final cappedDaily = Map<String, Map<String, dynamic>>.fromEntries(
      dailyKeys.take(UserGamificationDoc.maxDailyResults).map((k) => MapEntry(k, daily[k]!)),
    );

    final mergedXp = (local.totalXp >= remote.totalXp ? local.totalXp : remote.totalXp)
        .clamp(0, UserGamificationDoc.maxXp);

    return UserGamificationDoc(
      totalXp: mergedXp,
      awardedEventIds: events,
      recentTransactions: cappedTx,
      achievements: cappedAch,
      dailyResults: cappedDaily,
      lastLessonId: local.lastLessonId ?? remote.lastLessonId,
    );
  }

  /// Last-write-wins preference merge (defaults to [local] when timestamps tie or absent).
  static UserPreferencesDoc mergePreferences(
    UserPreferencesDoc local,
    UserPreferencesDoc remote,
  ) {
    final lt = local.updatedAt;
    final rt = remote.updatedAt;
    if (lt != null && rt != null && rt.isAfter(lt)) {
      return remote;
    }
    return local;
  }
}
