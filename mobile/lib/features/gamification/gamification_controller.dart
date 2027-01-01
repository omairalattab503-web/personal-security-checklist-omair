import 'package:flutter/foundation.dart';

import '../../state/app_controller.dart';
import 'daily_challenge_bank.dart';
import 'gamification_models.dart';
import 'gamification_repository.dart';
import 'learning_paths_catalog.dart';

/// Central state controller for Phase 2 — Learning Journey, XP Ledger,
/// Levels, Achievement Badges, and Daily Cyber Challenge.
///
/// Strictly additive and idempotent:
/// - Listens to [AppController] to award XP once per completed lesson/pathway
///   without modifying or deleting any existing Phase 1 progress.
/// - Prevents duplicate rewards using unique persistent `eventId` keys.
class GamificationController extends ChangeNotifier {
  GamificationController({
    required this.appController,
    GamificationRepository? repository,
    DateTime Function()? clock,
  })  : _repository = repository ?? GamificationRepository(),
        _clock = clock ?? DateTime.now;

  final AppController appController;
  final GamificationRepository _repository;
  final DateTime Function() _clock;

  bool _initialized = false;
  bool _disposed = false;
  int _totalXp = 0;
  final Set<String> _awardedEventIds = {};
  List<XpTransaction> _transactions = [];
  Map<String, UserAchievement> _achievements = {};
  Map<String, DailyChallengeResult> _dailyResults = {};
  String? _lastLessonId;
  GamificationRewardEvent? _pendingCelebration;
  bool _syncing = false;

  bool get initialized => _initialized;
  int get totalXp => _totalXp;
  UserLevel get userLevel => LevelCatalog.resolve(_totalXp);

  UserXp get userXp => UserXp(
        totalXp: _totalXp,
        recentXp: _transactions.isNotEmpty ? _transactions.first.amount : 0,
        transactions: List.unmodifiable(_transactions),
      );

  List<XpTransaction> get transactions => List.unmodifiable(_transactions);
  Map<String, UserAchievement> get unlockedAchievements =>
      Map.unmodifiable(_achievements);
  int get unlockedBadgesCount => _achievements.length;
  int get completedDailyChallengesCount => _dailyResults.length;
  String? get lastLessonId => _lastLessonId;
  GamificationRewardEvent? get pendingCelebration => _pendingCelebration;

  DateTime get _now => _clock();
  String get todayDateKey => DailyChallengeBank.dateKeyFor(_now);
  DailyChallenge get todayChallenge => DailyChallengeBank.challengeForDate(_now);
  DailyChallengeResult? get todayResult => _dailyResults[todayDateKey];
  bool get isTodayChallengeCompleted => todayResult != null;

  bool isBadgeUnlocked(String achievementId) =>
      _achievements.containsKey(achievementId);

  UserAchievement? achievementRecord(String achievementId) =>
      _achievements[achievementId];

  Achievement? get latestUnlockedAchievement {
    if (_achievements.isEmpty) return null;
    final sorted = _achievements.values.toList()
      ..sort((a, b) => b.unlockedAt.compareTo(a.unlockedAt));
    return AchievementCatalog.byId(sorted.first.achievementId);
  }

  /// Builds live [LearningProgress] from the real 258-item bundle without
  /// duplicating or modifying any content.
  LearningProgress get learningProgress {
    final pathProgressList = <LearningPathProgress>[];
    var totalLessons = 0;
    var completedLessons = 0;
    var completedPathways = 0;
    LessonProgress? resumeLesson;
    LessonProgress? firstUnfinished;

    for (final path in LearningPathsCatalog.all) {
      final rawItems = <(dynamic section, dynamic item)>[];
      for (final slug in path.sectionSlugs) {
        final section = appController.bundle.sectionBySlug(slug);
        if (section == null) continue;
        for (final item in section.checklist) {
          rawItems.add((section, item));
        }
      }

      var foundCurrent = false;
      var pathDone = 0;
      final lessonEntries = <LessonProgress>[];
      LessonProgress? pathCurrent;

      for (final pair in rawItems) {
        final section = pair.$1;
        final item = pair.$2;
        final done = appController.isCompleted(item.id as String);
        final viewed = appController.isItemViewed(item.id as String);
        LessonStatus status;
        if (done) {
          status = LessonStatus.completed;
          pathDone++;
        } else if (!foundCurrent) {
          status = LessonStatus.current;
          foundCurrent = true;
        } else {
          status = LessonStatus.upcoming;
        }

        final lp = LessonProgress(
          section: section,
          item: item,
          status: status,
          viewed: viewed,
        );
        lessonEntries.add(lp);
        if (status == LessonStatus.current && pathCurrent == null) {
          pathCurrent = lp;
        }
        if (item.id == _lastLessonId && !done) {
          resumeLesson = lp;
        }
        if (!done && firstUnfinished == null) {
          firstUnfinished = lp;
        }
      }

      final pathProgress = LearningPathProgress(
        path: path,
        lessons: List.unmodifiable(lessonEntries),
        completedCount: pathDone,
        totalCount: lessonEntries.length,
        currentLesson: pathCurrent,
      );
      pathProgressList.add(pathProgress);
      totalLessons += lessonEntries.length;
      completedLessons += pathDone;
      if (pathProgress.isCompleted) completedPathways++;
    }

    return LearningProgress(
      pathways: List.unmodifiable(pathProgressList),
      completedLessons: completedLessons,
      totalLessons: totalLessons,
      completedPathways: completedPathways,
      continueLesson: resumeLesson ?? firstUnfinished,
    );
  }

  Future<void> init() async {
    final snapshot = await _repository.load();
    _totalXp = snapshot.totalXp;
    _awardedEventIds
      ..clear()
      ..addAll(snapshot.awardedEventIds);
    _transactions = List<XpTransaction>.from(snapshot.transactions);
    _achievements = Map<String, UserAchievement>.from(snapshot.achievements);
    _dailyResults = Map<String, DailyChallengeResult>.from(snapshot.dailyResults);
    _lastLessonId = snapshot.lastLessonId;
    _initialized = true;

    appController.addListener(_onAppControllerChanged);

    // Silent reconciliation: awards any XP/badges for existing completed items
    // idempotently without showing popups on cold start.
    await _reconcileFromAppProgress(emitCelebration: false);
    if (!_disposed) notifyListeners();
  }

  void _onAppControllerChanged() {
    if (_syncing || !_initialized || _disposed) return;
    _reconcileFromAppProgress(emitCelebration: true);
  }

  Future<void> _reconcileFromAppProgress({required bool emitCelebration}) async {
    if (_syncing) return;
    _syncing = true;
    try {
      final levelBefore = userLevel.current.level;
      var xpDelta = 0;
      final newBadges = <Achievement>[];
      var changed = false;

      // Update last viewed/interacted lesson if available
      final recent = appController.recentLessons;
      if (recent.isNotEmpty && recent.first.item.id != _lastLessonId) {
        _lastLessonId = recent.first.item.id;
        changed = true;
      }

      final progress = learningProgress;
      final now = _now;

      // Award +10 XP once per completed lesson
      for (final p in progress.pathways) {
        for (final lp in p.lessons) {
          if (lp.status == LessonStatus.completed) {
            final eventId = 'lesson:${lp.item.id}';
            if (_awardedEventIds.add(eventId)) {
              final tx = XpTransaction(
                eventId: eventId,
                type: XpActivityType.lessonCompleted,
                amount: XpScoringRules.lessonCompleted,
                timestamp: now,
                titleAr: 'إكمال درس: ${lp.item.ar.point}',
                titleEn: 'Lesson completed: ${lp.item.en.point}',
                referenceId: lp.item.id,
              );
              _recordTransaction(tx);
              xpDelta += tx.amount;
              changed = true;
            }
          }
        }
        // Award +50 XP once per completed pathway
        if (p.isCompleted) {
          final eventId = 'pathway:${p.path.id}';
          if (_awardedEventIds.add(eventId)) {
            final tx = XpTransaction(
              eventId: eventId,
              type: XpActivityType.pathwayCompleted,
              amount: XpScoringRules.pathwayCompleted,
              timestamp: now,
              titleAr: 'إكمال مسار: ${p.path.titleAr}',
              titleEn: 'Pathway completed: ${p.path.titleEn}',
              referenceId: p.path.id,
            );
            _recordTransaction(tx);
            xpDelta += tx.amount;
            changed = true;
          }
        }
      }

      final unlocked = _evaluateBadges(progress, now);
      if (unlocked.isNotEmpty) {
        newBadges.addAll(unlocked);
        changed = true;
      }

      if (changed) {
        final levelAfter = userLevel.current;
        if (emitCelebration && (levelAfter.level > levelBefore || newBadges.isNotEmpty)) {
          _pendingCelebration = GamificationRewardEvent(
            xpDelta: xpDelta,
            newLevel: levelAfter.level > levelBefore ? levelAfter : null,
            unlockedBadges: newBadges,
          );
        }
        await _persist();
        if (!_disposed) notifyListeners();
      }
    } finally {
      _syncing = false;
    }
  }

  /// Awards `+20 XP` once for passing an eligible quiz (e.g. story quiz).
  Future<bool> recordQuizPassed({
    required String quizId,
    required String titleAr,
    required String titleEn,
  }) async {
    final eventId = 'quiz:$quizId';
    if (_awardedEventIds.contains(eventId)) return false;

    final levelBefore = userLevel.current.level;
    final now = _now;
    _awardedEventIds.add(eventId);
    final tx = XpTransaction(
      eventId: eventId,
      type: XpActivityType.quizPassed,
      amount: XpScoringRules.quizPassed,
      timestamp: now,
      titleAr: 'اجتياز اختبار: $titleAr',
      titleEn: 'Quiz passed: $titleEn',
      referenceId: quizId,
    );
    _recordTransaction(tx);

    final newBadges = _evaluateBadges(learningProgress, now);
    final levelAfter = userLevel.current;
    if (levelAfter.level > levelBefore || newBadges.isNotEmpty) {
      _pendingCelebration = GamificationRewardEvent(
        xpDelta: tx.amount,
        newLevel: levelAfter.level > levelBefore ? levelAfter : null,
        unlockedBadges: newBadges,
      );
    }

    await _persist();
    if (!_disposed) notifyListeners();
    return true;
  }

  /// Validates and records today's Daily Cyber Challenge answer.
  ///
  /// Strictly awards `+15 XP` at most once per local calendar day (`YYYY-MM-DD`).
  /// Subsequent calls on the same day return the already-recorded result without
  /// modifying it or issuing duplicate XP.
  Future<DailyChallengeResult> submitDailyChallengeAnswer(int selectedIndex) async {
    final dateKey = todayDateKey;
    final existing = _dailyResults[dateKey];
    if (existing != null) return existing;

    final challenge = todayChallenge;
    final now = _now;
    final isCorrect = selectedIndex == challenge.correctIndex;
    final eventId = 'daily:$dateKey';
    final levelBefore = userLevel.current.level;
    var xpAwarded = 0;

    if (_awardedEventIds.add(eventId)) {
      xpAwarded = XpScoringRules.dailyChallengeCompleted;
      final tx = XpTransaction(
        eventId: eventId,
        type: XpActivityType.dailyChallengeCompleted,
        amount: xpAwarded,
        timestamp: now,
        titleAr: 'إكمال تحدي اليوم ($dateKey)',
        titleEn: 'Daily challenge completed ($dateKey)',
        referenceId: challenge.id,
      );
      _recordTransaction(tx);
    }

    final result = DailyChallengeResult(
      dateKey: dateKey,
      challengeId: challenge.id,
      selectedIndex: selectedIndex,
      isCorrect: isCorrect,
      completedAt: now,
      xpAwarded: xpAwarded,
    );
    _dailyResults[dateKey] = result;

    final newBadges = _evaluateBadges(learningProgress, now);
    final levelAfter = userLevel.current;
    if (levelAfter.level > levelBefore || newBadges.isNotEmpty) {
      _pendingCelebration = GamificationRewardEvent(
        xpDelta: xpAwarded,
        newLevel: levelAfter.level > levelBefore ? levelAfter : null,
        unlockedBadges: newBadges,
      );
    }

    await _persist();
    if (!_disposed) notifyListeners();
    return result;
  }

  /// Tracks the user's latest visited lesson for "Continue Learning".
  Future<void> setLastLesson(String itemId) async {
    if (itemId.isEmpty || itemId == _lastLessonId) return;
    _lastLessonId = itemId;
    await _persist();
    if (!_disposed) notifyListeners();
  }

  GamificationRewardEvent? consumeCelebration() {
    final event = _pendingCelebration;
    _pendingCelebration = null;
    return event;
  }

  void _recordTransaction(XpTransaction tx) {
    _totalXp += tx.amount;
    _transactions = [tx, ..._transactions].take(GamificationRepository.maxStoredTransactions).toList();
  }

  List<Achievement> _evaluateBadges(LearningProgress progress, DateTime now) {
    final unlockedNow = <Achievement>[];
    final completedLessons = progress.completedLessons;
    final completedPathways = progress.completedPathways;
    final completedChallenges = _dailyResults.length;

    for (final badge in AchievementCatalog.all) {
      if (_achievements.containsKey(badge.id)) continue;
      final qualifies = switch (badge.category) {
        AchievementCategory.learning => completedLessons >= badge.targetCount,
        AchievementCategory.challenge => completedChallenges >= badge.targetCount,
        AchievementCategory.journey => completedPathways >= badge.targetCount,
      };
      if (qualifies) {
        _achievements[badge.id] = UserAchievement(
          achievementId: badge.id,
          unlockedAt: now,
        );
        unlockedNow.add(badge);
      }
    }
    return unlockedNow;
  }

  Future<void> _persist() async {
    await _repository.save(
      GamificationSnapshot(
        totalXp: _totalXp,
        awardedEventIds: _awardedEventIds,
        transactions: _transactions,
        achievements: _achievements,
        dailyResults: _dailyResults,
        lastLessonId: _lastLessonId,
      ),
    );
    onGamificationChanged?.call();
  }

  VoidCallback? onGamificationChanged;

  GamificationSnapshot exportSnapshot() => GamificationSnapshot(
        totalXp: _totalXp,
        awardedEventIds: Set<String>.from(_awardedEventIds),
        transactions: List<XpTransaction>.from(_transactions),
        achievements: Map<String, UserAchievement>.from(_achievements),
        dailyResults: Map<String, DailyChallengeResult>.from(_dailyResults),
        lastLessonId: _lastLessonId,
      );

  Map<String, dynamic> exportBackupMap() => {
        'totalXp': _totalXp,
        'awardedEventIds': _awardedEventIds.toList()..sort(),
        'transactions': [
          for (final t in _transactions.take(GamificationRepository.maxStoredTransactions))
            t.toJson(),
        ],
        'achievements': {
          for (final e in _achievements.entries) e.key: e.value.toJson(),
        },
        'dailyResults': {
          for (final e in _dailyResults.entries) e.key: e.value.toJson(),
        },
        if (_lastLessonId != null) 'lastLessonId': _lastLessonId,
      };

  Future<void> reloadFromScope(String scopePrefix) async {
    _repository.setScopePrefix(scopePrefix);
    final snap = await _repository.load();
    _totalXp = snap.totalXp;
    _awardedEventIds
      ..clear()
      ..addAll(snap.awardedEventIds);
    _transactions = List<XpTransaction>.from(snap.transactions);
    _achievements = Map<String, UserAchievement>.from(snap.achievements);
    _dailyResults = Map<String, DailyChallengeResult>.from(snap.dailyResults);
    _lastLessonId = snap.lastLessonId;
    if (!_disposed) notifyListeners();
  }

  Future<void> applySyncedSnapshot(
    GamificationSnapshot snapshot, {
    String? scopePrefix,
    bool triggerSyncCallback = false,
  }) async {
    if (scopePrefix != null) _repository.setScopePrefix(scopePrefix);
    _totalXp = snapshot.totalXp;
    _awardedEventIds
      ..clear()
      ..addAll(snapshot.awardedEventIds);
    _transactions = List<XpTransaction>.from(snapshot.transactions);
    _achievements = Map<String, UserAchievement>.from(snapshot.achievements);
    _dailyResults = Map<String, DailyChallengeResult>.from(snapshot.dailyResults);
    _lastLessonId = snapshot.lastLessonId;
    await _persist();
    if (!_disposed) notifyListeners();
    if (triggerSyncCallback) onGamificationChanged?.call();
  }

  @override
  void dispose() {
    _disposed = true;
    appController.removeListener(_onAppControllerChanged);
    super.dispose();
  }
}
