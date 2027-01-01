import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'gamification_controller.dart';
import 'gamification_models.dart';

/// Displays Level progression, categorized Achievement Badges, and XP ledger.
class AchievementsXpScreen extends StatelessWidget {
  const AchievementsXpScreen({
    super.key,
    required this.appController,
    required this.gamificationController,
  });

  final AppController appController;
  final GamificationController gamificationController;

  static String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appController, gamificationController]),
      builder: (context, _) {
        final p = NexaryxPalette.of(context);
        final s = appController.strings;
        final isAr = appController.isAr;
        final level = gamificationController.userLevel;
        final transactions = gamificationController.transactions;

        return Scaffold(
          appBar: AppBar(title: Text(s.badgesSectionTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              // Level Progression Hero Card
              StaggeredEntrance(
                index: 0,
                child: NexaryxCard(
                  padding: EdgeInsets.zero,
                  borderColor: p.stroke,
                  child: AuroraBackdrop(
                    borderRadius: 22,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GradientMedallion(
                                icon: level.current.icon,
                                colors: p.heroGradient,
                                size: 52,
                                iconSize: 26,
                                radius: 16,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${s.levelLabel(level.current.level)} · ${level.current.title(isAr)}',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${level.totalXp} XP',
                                      style: TextStyle(
                                        fontFamily: NexaryxTheme.displayFontOf(context),
                                        color: p.gold,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: level.progress,
                              minHeight: 8,
                              color: p.gold,
                              backgroundColor: p.track,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            level.next != null
                                ? s.xpToNextLevel(level.xpRemaining, level.next!.level)
                                : s.maxLevelReached,
                            style: TextStyle(color: p.sub, fontSize: 12.2, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.levelDisclaimer,
                            style: TextStyle(color: p.sub, fontSize: 11.2, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Categorized Badges
              for (final cat in AchievementCategory.values) ...[
                Text(
                  s.badgeCategoryLabel(cat.name),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                for (final badge in AchievementCatalog.all.where((b) => b.category == cat)) ...[
                  _AchievementDetailCard(
                    badge: badge,
                    record: gamificationController.achievementRecord(badge.id),
                    isAr: isAr,
                    unlockedLabel: s.badgeUnlockedLabel,
                    lockedLabel: s.badgeLockedLabel,
                    earnedOnText: gamificationController.achievementRecord(badge.id) != null
                        ? s.earnedOnLabel(
                            _formatDate(
                              gamificationController.achievementRecord(badge.id)!.unlockedAt,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),
              ],

              // XP Activity History
              Text(
                s.xpHistoryTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (transactions.isEmpty)
                NexaryxEmptyState(
                  icon: Icons.bolt_outlined,
                  title: s.xpHistoryEmpty,
                  imageAsset: CyberelleAssets.emptyNoAchievements,
                )
              else
                NexaryxCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      for (var i = 0; i < transactions.length; i++) ...[
                        if (i > 0) const Divider(),
                        ListTile(
                          leading: Icon(
                            switch (transactions[i].type) {
                              XpActivityType.lessonCompleted => Icons.menu_book_rounded,
                              XpActivityType.quizPassed => Icons.quiz_rounded,
                              XpActivityType.dailyChallengeCompleted => Icons.bolt_rounded,
                              XpActivityType.pathwayCompleted => Icons.route_rounded,
                            },
                            color: p.gold,
                            size: 20,
                          ),
                          title: Text(
                            transactions[i].title(isAr),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.2, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            _formatDate(transactions[i].timestamp),
                            style: TextStyle(color: p.sub, fontSize: 11.2),
                          ),
                          trailing: Text(
                            s.xpBadge(transactions[i].amount),
                            style: TextStyle(
                              color: p.essential,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AchievementDetailCard extends StatelessWidget {
  const _AchievementDetailCard({
    required this.badge,
    required this.record,
    required this.isAr,
    required this.unlockedLabel,
    required this.lockedLabel,
    this.earnedOnText,
  });

  final Achievement badge;
  final UserAchievement? record;
  final bool isAr;
  final String unlockedLabel;
  final String lockedLabel;
  final String? earnedOnText;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final unlocked = record != null;

    return NexaryxCard(
      padding: const EdgeInsets.all(14),
      borderColor: unlocked ? p.gold.withValues(alpha: 0.45) : p.line,
      child: Opacity(
        opacity: unlocked ? 1.0 : 0.65,
        child: Row(
          children: [
            CyberelleArtBadge(
              assetPath: CyberelleAssets.achievementBadge(badge.id),
              size: 52,
              radius: 14,
              dimmed: !unlocked,
              fallbackIcon: badge.icon,
              fallbackColors: unlocked ? p.heroGradient : [p.track, p.track],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        badge.title(isAr),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: (unlocked ? p.essential : p.sub).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          unlocked ? unlockedLabel : lockedLabel,
                          style: TextStyle(
                            color: unlocked ? p.essential : p.sub,
                            fontSize: 10.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    badge.description(isAr),
                    style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.4),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    earnedOnText ?? badge.requirement(isAr),
                    style: TextStyle(
                      color: unlocked ? p.gold : p.sub,
                      fontSize: 11.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
