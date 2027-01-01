import 'package:flutter/material.dart';

import '../../data/models/bundle_models.dart';

/// Centralized, configurable XP scoring rules for Phase 2.
class XpScoringRules {
  const XpScoringRules._();

  static const int lessonCompleted = 10;
  static const int quizPassed = 20;
  static const int dailyChallengeCompleted = 15;
  static const int pathwayCompleted = 50;
}

enum XpActivityType {
  lessonCompleted,
  quizPassed,
  dailyChallengeCompleted,
  pathwayCompleted;

  static XpActivityType fromWire(String? raw) {
    for (final t in XpActivityType.values) {
      if (t.name == raw) return t;
    }
    return XpActivityType.lessonCompleted;
  }
}

/// Immutable ledger record for a single awarded XP event.
///
/// Each unique [eventId] (e.g. `lesson:<id>`, `quiz:<id>`, `daily:<YYYY-MM-DD>`,
/// `pathway:<pathId>`) can be awarded at most once.
class XpTransaction {
  const XpTransaction({
    required this.eventId,
    required this.type,
    required this.amount,
    required this.timestamp,
    required this.titleAr,
    required this.titleEn,
    this.referenceId = '',
  });

  final String eventId;
  final XpActivityType type;
  final int amount;
  final DateTime timestamp;
  final String titleAr;
  final String titleEn;
  final String referenceId;

  String title(bool isAr) => isAr ? titleAr : titleEn;

  factory XpTransaction.fromJson(Map<String, dynamic> json) => XpTransaction(
        eventId: (json['eventId'] ?? '').toString(),
        type: XpActivityType.fromWire(json['type']?.toString()),
        amount: json['amount'] is int ? json['amount'] as int : 0,
        timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        titleAr: (json['titleAr'] ?? '').toString(),
        titleEn: (json['titleEn'] ?? '').toString(),
        referenceId: (json['referenceId'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'type': type.name,
        'amount': amount,
        'timestamp': timestamp.toIso8601String(),
        'titleAr': titleAr,
        'titleEn': titleEn,
        if (referenceId.isNotEmpty) 'referenceId': referenceId,
      };
}

class UserXp {
  const UserXp({
    required this.totalXp,
    required this.recentXp,
    required this.transactions,
  });

  final int totalXp;
  final int recentXp;
  final List<XpTransaction> transactions;
}

class LevelDefinition {
  const LevelDefinition({
    required this.level,
    required this.requiredXp,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
  });

  final int level;
  final int requiredXp;
  final String titleAr;
  final String titleEn;
  final IconData icon;

  String title(bool isAr) => isAr ? titleAr : titleEn;
}

/// Configurable learning level catalog (motivational awareness stages — NOT
/// professional certifications).
class LevelCatalog {
  const LevelCatalog._();

  static const List<LevelDefinition> levels = [
    LevelDefinition(
      level: 1,
      requiredXp: 0,
      titleAr: 'مستكشفة الأمان',
      titleEn: 'Safety Explorer',
      icon: Icons.explore_outlined,
    ),
    LevelDefinition(
      level: 2,
      requiredXp: 100,
      titleAr: 'واعية رقمياً',
      titleEn: 'Digital Aware',
      icon: Icons.auto_awesome_outlined,
    ),
    LevelDefinition(
      level: 3,
      requiredXp: 300,
      titleAr: 'حارسة البيانات',
      titleEn: 'Data Guardian',
      icon: Icons.shield_outlined,
    ),
    LevelDefinition(
      level: 4,
      requiredXp: 600,
      titleAr: 'درع الحماية',
      titleEn: 'Protection Shield',
      icon: Icons.verified_user_outlined,
    ),
    LevelDefinition(
      level: 5,
      requiredXp: 1000,
      titleAr: 'رائدة الوعي السيبراني',
      titleEn: 'Awareness Champion',
      icon: Icons.workspace_premium_outlined,
    ),
  ];

  static UserLevel resolve(int totalXp) {
    final safeXp = totalXp < 0 ? 0 : totalXp;
    var currentIdx = 0;
    for (var i = 0; i < levels.length; i++) {
      if (safeXp >= levels[i].requiredXp) {
        currentIdx = i;
      }
    }
    final current = levels[currentIdx];
    final next = currentIdx + 1 < levels.length ? levels[currentIdx + 1] : null;
    if (next == null) {
      return UserLevel(
        current: current,
        next: null,
        totalXp: safeXp,
        xpIntoLevel: safeXp - current.requiredXp,
        xpNeededForNext: 0,
        xpRemaining: 0,
        progress: 1.0,
      );
    }
    final span = next.requiredXp - current.requiredXp;
    final into = safeXp - current.requiredXp;
    return UserLevel(
      current: current,
      next: next,
      totalXp: safeXp,
      xpIntoLevel: into,
      xpNeededForNext: span,
      xpRemaining: (next.requiredXp - safeXp).clamp(0, span),
      progress: span <= 0 ? 1.0 : (into / span).clamp(0.0, 1.0),
    );
  }
}

class UserLevel {
  const UserLevel({
    required this.current,
    required this.next,
    required this.totalXp,
    required this.xpIntoLevel,
    required this.xpNeededForNext,
    required this.xpRemaining,
    required this.progress,
  });

  final LevelDefinition current;
  final LevelDefinition? next;
  final int totalXp;
  final int xpIntoLevel;
  final int xpNeededForNext;
  final int xpRemaining;
  final double progress;
}

enum AchievementCategory { learning, challenge, journey }

class Achievement {
  const Achievement({
    required this.id,
    required this.category,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.requirementAr,
    required this.requirementEn,
    required this.targetCount,
    required this.icon,
  });

  final String id;
  final AchievementCategory category;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final String requirementAr;
  final String requirementEn;
  final int targetCount;
  final IconData icon;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String description(bool isAr) => isAr ? descriptionAr : descriptionEn;
  String requirement(bool isAr) => isAr ? requirementAr : requirementEn;
}

/// Configurable catalog of Phase 2 achievement badges.
class AchievementCatalog {
  const AchievementCatalog._();

  static const List<Achievement> all = [
    // Learning achievements
    Achievement(
      id: 'first_step',
      category: AchievementCategory.learning,
      titleAr: 'الخطوة الأولى',
      titleEn: 'First Step',
      descriptionAr: 'أكملتِ أول درس في رحلة الأمان الرقمي.',
      descriptionEn: 'Completed your very first digital safety lesson.',
      requirementAr: 'إكمال درس واحد',
      requirementEn: 'Complete 1 lesson',
      targetCount: 1,
      icon: Icons.auto_awesome_rounded,
    ),
    Achievement(
      id: 'curious_learner',
      category: AchievementCategory.learning,
      titleAr: 'متعلّمة شغوفة',
      titleEn: 'Curious Learner',
      descriptionAr: 'خطوات متتالية تبني وعيكِ بثقة.',
      descriptionEn: 'Consistent steps building confident awareness.',
      requirementAr: 'إكمال 5 دروس',
      requirementEn: 'Complete 5 lessons',
      targetCount: 5,
      icon: Icons.menu_book_rounded,
    ),
    Achievement(
      id: 'knowledge_seeker',
      category: AchievementCategory.learning,
      titleAr: 'باحثة عن المعرفة',
      titleEn: 'Knowledge Seeker',
      descriptionAr: 'أصبحت معرفتكِ درعاً قوياً ضد المخاطر.',
      descriptionEn: 'Your knowledge is becoming a strong digital shield.',
      requirementAr: 'إكمال 25 درساً',
      requirementEn: 'Complete 25 lessons',
      targetCount: 25,
      icon: Icons.psychology_rounded,
    ),
    Achievement(
      id: 'dedicated_learner',
      category: AchievementCategory.learning,
      titleAr: 'متعلّمة مثابرة',
      titleEn: 'Dedicated Learner',
      descriptionAr: 'إنجاز مميز يعكس التزامكِ بحماية عالمكِ الرقمي.',
      descriptionEn: 'An impressive milestone of commitment to digital safety.',
      requirementAr: 'إكمال 50 درساً',
      requirementEn: 'Complete 50 lessons',
      targetCount: 50,
      icon: Icons.workspace_premium_rounded,
    ),
    // Challenge achievements
    Achievement(
      id: 'first_challenge',
      category: AchievementCategory.challenge,
      titleAr: 'أول تحدٍّ',
      titleEn: 'First Challenge',
      descriptionAr: 'أتممتِ أول تحدٍّ سيبراني يومي بنجاح.',
      descriptionEn: 'Completed your first daily cyber challenge.',
      requirementAr: 'إكمال تحدٍّ يومي واحد',
      requirementEn: 'Complete 1 daily challenge',
      targetCount: 1,
      icon: Icons.bolt_rounded,
    ),
    Achievement(
      id: 'challenge_master',
      category: AchievementCategory.challenge,
      titleAr: 'بطلة التحديات',
      titleEn: 'Challenge Master',
      descriptionAr: 'استمرارية رائعة في اختبار وعيكِ الأمني يومياً.',
      descriptionEn: 'Great consistency testing your security awareness daily.',
      requirementAr: 'إكمال 7 تحديات يومية',
      requirementEn: 'Complete 7 daily challenges',
      targetCount: 7,
      icon: Icons.local_fire_department_rounded,
    ),
    // Journey achievements
    Achievement(
      id: 'first_journey',
      category: AchievementCategory.journey,
      titleAr: 'أول مسار مكتمل',
      titleEn: 'First Journey',
      descriptionAr: 'أنهيتِ أول مسار تعلّم كامل في المنصة.',
      descriptionEn: 'Completed your first full learning pathway.',
      requirementAr: 'إكمال مسار تعلّم واحد',
      requirementEn: 'Complete 1 learning pathway',
      targetCount: 1,
      icon: Icons.route_rounded,
    ),
    Achievement(
      id: 'journey_explorer',
      category: AchievementCategory.journey,
      titleAr: 'مستكشفة المسارات',
      titleEn: 'Journey Explorer',
      descriptionAr: 'رحلة متكاملة عبر ثلاثة مسارات للأمان الرقمي.',
      descriptionEn: 'A well-rounded journey across three safety pathways.',
      requirementAr: 'إكمال 3 مسارات تعلّم',
      requirementEn: 'Complete 3 learning pathways',
      targetCount: 3,
      icon: Icons.emoji_events_rounded,
    ),
  ];

  static Achievement? byId(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }
}

class UserAchievement {
  const UserAchievement({
    required this.achievementId,
    required this.unlockedAt,
  });

  final String achievementId;
  final DateTime unlockedAt;

  factory UserAchievement.fromJson(Map<String, dynamic> json) => UserAchievement(
        achievementId: (json['achievementId'] ?? '').toString(),
        unlockedAt: DateTime.tryParse((json['unlockedAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  Map<String, dynamic> toJson() => {
        'achievementId': achievementId,
        'unlockedAt': unlockedAt.toIso8601String(),
      };
}

class LearningPath {
  const LearningPath({
    required this.id,
    required this.order,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.sectionSlugs,
    required this.icon,
  });

  final String id;
  final int order;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final List<String> sectionSlugs;
  final IconData icon;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String description(bool isAr) => isAr ? descriptionAr : descriptionEn;
}

enum LessonStatus { completed, current, upcoming }

class LessonProgress {
  const LessonProgress({
    required this.section,
    required this.item,
    required this.status,
    required this.viewed,
  });

  final SecuritySection section;
  final ChecklistItem item;
  final LessonStatus status;
  final bool viewed;
}

class LearningPathProgress {
  const LearningPathProgress({
    required this.path,
    required this.lessons,
    required this.completedCount,
    required this.totalCount,
    required this.currentLesson,
  });

  final LearningPath path;
  final List<LessonProgress> lessons;
  final int completedCount;
  final int totalCount;
  final LessonProgress? currentLesson;

  bool get isCompleted => totalCount > 0 && completedCount >= totalCount;
  int get percent => totalCount == 0 ? 0 : ((completedCount * 100) / totalCount).round();
  double get ratio => totalCount == 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);
}

class LearningProgress {
  const LearningProgress({
    required this.pathways,
    required this.completedLessons,
    required this.totalLessons,
    required this.completedPathways,
    required this.continueLesson,
  });

  final List<LearningPathProgress> pathways;
  final int completedLessons;
  final int totalLessons;
  final int completedPathways;
  final LessonProgress? continueLesson;

  int get overallPercent =>
      totalLessons == 0 ? 0 : ((completedLessons * 100) / totalLessons).round();
  double get overallRatio =>
      totalLessons == 0 ? 0.0 : (completedLessons / totalLessons).clamp(0.0, 1.0);
}

enum DailyChallengeType {
  multipleChoice,
  trueFalse,
  scenario,
  securityAction,
}

class DailyChallenge {
  const DailyChallenge({
    required this.id,
    required this.type,
    required this.categoryAr,
    required this.categoryEn,
    this.scenarioAr,
    this.scenarioEn,
    required this.questionAr,
    required this.questionEn,
    required this.optionsAr,
    required this.optionsEn,
    required this.correctIndex,
    required this.explanationAr,
    required this.explanationEn,
  });

  final String id;
  final DailyChallengeType type;
  final String categoryAr;
  final String categoryEn;
  final String? scenarioAr;
  final String? scenarioEn;
  final String questionAr;
  final String questionEn;
  final List<String> optionsAr;
  final List<String> optionsEn;
  final int correctIndex;
  final String explanationAr;
  final String explanationEn;

  String category(bool isAr) => isAr ? categoryAr : categoryEn;
  String? scenario(bool isAr) => isAr ? scenarioAr : scenarioEn;
  String question(bool isAr) => isAr ? questionAr : questionEn;
  List<String> options(bool isAr) => isAr ? optionsAr : optionsEn;
  String explanation(bool isAr) => isAr ? explanationAr : explanationEn;
}

class DailyChallengeResult {
  const DailyChallengeResult({
    required this.dateKey,
    required this.challengeId,
    required this.selectedIndex,
    required this.isCorrect,
    required this.completedAt,
    required this.xpAwarded,
  });

  final String dateKey;
  final String challengeId;
  final int selectedIndex;
  final bool isCorrect;
  final DateTime completedAt;
  final int xpAwarded;

  factory DailyChallengeResult.fromJson(Map<String, dynamic> json) =>
      DailyChallengeResult(
        dateKey: (json['dateKey'] ?? '').toString(),
        challengeId: (json['challengeId'] ?? '').toString(),
        selectedIndex: json['selectedIndex'] is int ? json['selectedIndex'] as int : 0,
        isCorrect: json['isCorrect'] == true,
        completedAt: DateTime.tryParse((json['completedAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        xpAwarded: json['xpAwarded'] is int ? json['xpAwarded'] as int : 0,
      );

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'challengeId': challengeId,
        'selectedIndex': selectedIndex,
        'isCorrect': isCorrect,
        'completedAt': completedAt.toIso8601String(),
        'xpAwarded': xpAwarded,
      };
}

/// Pending celebration event emitted when a user levels up or unlocks badges.
class GamificationRewardEvent {
  const GamificationRewardEvent({
    required this.xpDelta,
    this.newLevel,
    this.unlockedBadges = const [],
  });

  final int xpDelta;
  final LevelDefinition? newLevel;
  final List<Achievement> unlockedBadges;

  bool get hasCelebration => newLevel != null || unlockedBadges.isNotEmpty;
}
