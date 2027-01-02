import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/adaptive_artwork_card.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/priority_badge.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import 'daily_challenge_screen.dart';
import 'gamification_controller.dart';
import 'gamification_models.dart';

/// Embedded Learning Journey sub-view inside Tab 02 (`تعلّمي`).
class LearningJourneyView extends StatelessWidget {
  const LearningJourneyView({
    super.key,
    required this.appController,
    required this.gamificationController,
    required this.onOpenLesson,
    required this.onOpenDailyChallenge,
  });

  final AppController appController;
  final GamificationController gamificationController;
  final void Function(SecuritySection section, ChecklistItem item) onOpenLesson;
  final VoidCallback onOpenDailyChallenge;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appController, gamificationController]),
      builder: (context, _) {
        final p = NexaryxPalette.of(context);
        final s = appController.strings;
        final isAr = appController.isAr;
        final progress = gamificationController.learningProgress;
        final resume = progress.continueLesson;
        final challengeDone = gamificationController.isTodayChallengeCompleted;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
          children: [
            // Overall Journey Progress Hero
            StaggeredEntrance(
              index: 0,
              child: NexaryxCard(
                padding: EdgeInsets.zero,
                borderColor: p.stroke,
                child: Column(
                  children: [
                    Builder(
                      builder: (context) {
                        final coverArt = VisualPresentationResolver.resolve(
                          themeId: appController.themeId,
                          placement: ArtworkPlacement.learningCover,
                        );
                        if (coverArt.family == ArtworkFamily.youth) {
                          return YouthWideHeroBanner(
                            artwork: coverArt,
                            eyebrow: s.adaptiveLearningCoverEyebrow,
                            title: s.adaptiveLearningCoverTitle,
                            subtitle: s.adaptiveLearningCoverSubtitle,
                            height: 142,
                            borderRadius: 21,
                            compactBottomCorners: true,
                          );
                        }
                        if (coverArt.family == ArtworkFamily.feminine) {
                          return ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(21),
                              ),
                              child: SizedBox(
                                height: 86,
                                width: double.infinity,
                                child: Image.asset(
                                  coverArt.assetPath,
                                  fit: BoxFit.cover,
                                  alignment: coverArt.alignment,
                                  cacheWidth: coverArt.cacheWidth,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                    AuroraBackdrop(
                      borderRadius: 22,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (progress.completedLessons == 0)
                                  const CyberelleArtBadge(
                                    assetPath: CyberelleAssets.emptyNoLearningProgress,
                                    size: 68,
                                    radius: 18,
                                    fallbackIcon: Icons.auto_stories_rounded,
                                  )
                                else
                                  RadialProgress(
                                    percent: progress.overallPercent,
                                    size: 74,
                                    strokeWidth: 7.5,
                                  ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.journeyTitle,
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s.completedOfTotal(
                                          progress.completedLessons,
                                          progress.totalLessons,
                                        ),
                                        style: TextStyle(color: p.sub, fontSize: 12.5),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        s.journeyPathwaysCompleted(
                                          progress.completedPathways,
                                          progress.pathways.length,
                                        ),
                                        style: TextStyle(
                                          color: p.gold,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (resume != null) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: NexaryxGradientButton(
                                  label: s.continueFromLastLesson,
                                  icon: Icons.play_arrow_rounded,
                                  onPressed: () {
                                    gamificationController.setLastLesson(resume.item.id);
                                    onOpenLesson(resume.section, resume.item);
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Daily Cyber Challenge quick banner
            StaggeredEntrance(
              index: 1,
              child: ScaleTap(
                onTap: onOpenDailyChallenge,
                child: NexaryxCard(
                  gradient: LinearGradient(colors: p.softGradient),
                  borderColor: p.stroke,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CyberelleArtBadge(
                        assetPath: CyberelleAssets.achievementDailyChallenge,
                        size: 46,
                        radius: 13,
                        fallbackIcon: challengeDone
                            ? Icons.check_circle_rounded
                            : Icons.bolt_rounded,
                        fallbackColors: challengeDone
                            ? [p.essential, p.info]
                            : p.heroGradient,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.dailyChallengeTitle,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              challengeDone
                                  ? s.dailyChallengeCompletedBadge
                                  : s.dailyChallengeSubtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: challengeDone ? p.essential : p.sub,
                                fontSize: 12,
                                fontWeight: challengeDone ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                        color: p.gold,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text(
              s.journeyMilestonesTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              s.journeySubtitle,
              style: TextStyle(color: p.sub, fontSize: 12.8),
            ),
            const SizedBox(height: 12),

            for (var i = 0; i < progress.pathways.length; i++) ...[
              StaggeredEntrance(
                index: (i + 2).clamp(0, 6),
                child: _PathwayCard(
                  progress: progress.pathways[i],
                  isAr: isAr,
                  onTap: () {
                    Navigator.of(context).push(
                      FadeSlideRoute<void>(
                        builder: (_) => PathwayDetailScreen(
                          appController: appController,
                          gamificationController: gamificationController,
                          pathId: progress.pathways[i].path.id,
                          onOpenLesson: onOpenLesson,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _PathwayCard extends StatelessWidget {
  const _PathwayCard({
    required this.progress,
    required this.isAr,
    required this.onTap,
  });

  final LearningPathProgress progress;
  final bool isAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = AppControllerStringsProxy(isAr);
    final path = progress.path;
    final grad = p.sectionGradient(
      path.sectionSlugs.isNotEmpty ? path.sectionSlugs.first : '',
    );

    return ScaleTap(
      onTap: onTap,
      child: NexaryxCard(
        padding: const EdgeInsets.all(15),
        borderColor: progress.isCompleted ? p.essential.withValues(alpha: 0.5) : p.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CyberelleArtBadge(
                  assetPath: CyberelleAssets.learningPath(path.id),
                  size: 52,
                  radius: 14,
                  fallbackIcon: path.icon,
                  fallbackColors:
                      progress.isCompleted ? [p.essential, p.info] : grad,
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
                            path.title(isAr),
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 15),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: p.tint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: progress.isCompleted
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 12,
                                        color: p.essential,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        isAr ? 'مكتمل' : 'Done',
                                        style: TextStyle(
                                          fontFamily: NexaryxTheme.labelFontOf(context),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.essential,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    '+${XpScoringRules.pathwayCompleted} XP',
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.labelFontOf(context),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.gold,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        path.description(isAr),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress.ratio,
                      minHeight: 6,
                      color: progress.isCompleted ? p.essential : grad.first,
                      backgroundColor: p.track,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${progress.completedCount}/${progress.totalCount} (${progress.percent}%)',
                  style: TextStyle(
                    color: p.sub,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            if (progress.currentLesson != null && !progress.isCompleted) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.play_circle_outline_rounded, size: 15, color: p.gold),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${s.currentLabel}: ${progress.currentLesson!.item.copy(isAr).point}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.gold, fontSize: 11.8, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppControllerStringsProxy {
  const AppControllerStringsProxy(this.isAr);
  final bool isAr;
  String get currentLabel => isAr ? 'الحالي' : 'Current';
}

/// Detail screen listing every lesson inside a single [LearningPath] lazily.
class PathwayDetailScreen extends StatelessWidget {
  const PathwayDetailScreen({
    super.key,
    required this.appController,
    required this.gamificationController,
    required this.pathId,
    required this.onOpenLesson,
  });

  final AppController appController;
  final GamificationController gamificationController;
  final String pathId;
  final void Function(SecuritySection section, ChecklistItem item) onOpenLesson;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appController, gamificationController]),
      builder: (context, _) {
        final p = NexaryxPalette.of(context);
        final s = appController.strings;
        final isAr = appController.isAr;
        final progress = gamificationController.learningProgress;
        final pathProgress = progress.pathways.firstWhere(
          (pp) => pp.path.id == pathId,
          orElse: () => progress.pathways.first,
        );
        final path = pathProgress.path;
        final grad = p.sectionGradient(
          path.sectionSlugs.isNotEmpty ? path.sectionSlugs.first : '',
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(path.title(isAr), overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: s.dailyChallengeTitle,
                onPressed: () {
                  Navigator.of(context).push(
                    FadeSlideRoute<void>(
                      builder: (_) => DailyChallengeScreen(
                        appController: appController,
                        gamificationController: gamificationController,
                      ),
                    ),
                  );
                },
                icon: Icon(Icons.bolt_rounded, color: p.gold),
              ),
            ],
          ),
          body: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
            itemCount: pathProgress.lessons.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: NexaryxCard(
                    gradient: LinearGradient(colors: p.softGradient),
                    borderColor: p.stroke,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CyberelleArtBadge(
                              assetPath: pathProgress.completedCount == 0
                                  ? CyberelleAssets.emptyPathwayNotStarted
                                  : CyberelleAssets.learningPath(path.id),
                              size: 52,
                              radius: 14,
                              fallbackIcon: path.icon,
                              fallbackColors: pathProgress.isCompleted
                                  ? [p.essential, p.info]
                                  : grad,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    path.title(isAr),
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${pathProgress.completedCount}/${pathProgress.totalCount} (${pathProgress.percent}%)',
                                    style: TextStyle(
                                      color: p.gold,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          path.description(isAr),
                          style: TextStyle(color: p.sub, fontSize: 13, height: 1.5),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: pathProgress.ratio,
                            minHeight: 7,
                            color: pathProgress.isCompleted ? p.essential : grad.first,
                            backgroundColor: p.track,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final lp = pathProgress.lessons[index - 1];
              final (statusLabel, statusColor, statusIcon) = switch (lp.status) {
                LessonStatus.completed => (
                    s.lessonStatusCompleted,
                    p.essential,
                    Icons.check_circle_rounded,
                  ),
                LessonStatus.current => (
                    s.lessonStatusCurrent,
                    p.gold,
                    Icons.play_circle_fill_rounded,
                  ),
                LessonStatus.upcoming => (
                    s.lessonStatusUpcoming,
                    p.sub,
                    Icons.circle_outlined,
                  ),
              };

              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: ScaleTap(
                  onTap: () {
                    gamificationController.setLastLesson(lp.item.id);
                    onOpenLesson(lp.section, lp.item);
                  },
                  child: NexaryxCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    borderColor: lp.status == LessonStatus.current
                        ? p.gold.withValues(alpha: 0.6)
                        : lp.status == LessonStatus.completed
                            ? p.essential.withValues(alpha: 0.35)
                            : p.line,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(statusIcon, color: statusColor, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lp.item.copy(isAr).point,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.8,
                                  color: lp.status == LessonStatus.completed ? p.sub : p.text,
                                  decoration: lp.status == LessonStatus.completed
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  PriorityBadge(
                                    priority: lp.item.priority,
                                    strings: s,
                                    compact: true,
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        sectionIconData(lp.section.icon),
                                        size: 12,
                                        color: p.sub,
                                      ),
                                      const SizedBox(width: 3),
                                      Flexible(
                                        child: Text(
                                          lp.section.copy(isAr).title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: p.sub, fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                          color: p.sub,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
