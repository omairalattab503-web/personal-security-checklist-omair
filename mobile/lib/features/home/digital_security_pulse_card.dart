import 'package:flutter/material.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

/// Home dashboard card displaying real, live educational metrics after unlock.
class DigitalSecurityPulseCard extends StatelessWidget {
  const DigitalSecurityPulseCard({
    super.key,
    required this.controller,
    this.onOpenLesson,
    required this.onOpenSection,
  });

  final AppController controller;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final s = controller.strings;
    final stats = controller.overallStats;
    final nextStep = controller.nextRecommendedStep;
    final challengeHit = nextStep != null
        ? (section: nextStep.section, item: nextStep.item)
        : (
            section: controller.dailyTip.section,
            item: controller.dailyTip.item,
          );
    final unlockedCount = controller.achievements.where((b) => b.unlocked).length;

    return NexaryxCard(
      padding: const EdgeInsets.all(18),
      borderColor: p.stroke,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [t.cardAccentStart, t.cardAccentEnd],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              GradientMedallion(
                icon: Icons.monitor_heart_rounded,
                colors: t.shieldOuterGradient,
                size: 40,
                iconSize: 20,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.pulseTitle,
                      style: TextStyle(
                        fontFamily: NexaryxTheme.displayFontOf(context),
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                    Text(
                      s.pulseSubtitle,
                      style: TextStyle(color: p.sub, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // A. مؤشر الوعي الرقمي & B. إنجازاتك التعليمية
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    children: [
                      RadialProgress(percent: stats.percent, size: 58, strokeWidth: 6),
                      const SizedBox(height: 8),
                      Text(
                        s.pulseAwarenessIndex,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    children: [
                      GradientMedallion(
                        icon: Icons.workspace_premium_rounded,
                        colors: [p.warmYellow, p.orange, p.gold],
                        size: 54,
                        iconSize: 26,
                        radius: 18,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.pulseAchievements,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.pulseLessonsCount(stats.done, stats.total),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.sub, fontSize: 10.5),
                      ),
                      if (unlockedCount > 0) ...[
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$unlockedCount / ${controller.achievements.length}',
                              style: TextStyle(
                                color: p.gold,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.star_rounded,
                              size: 12,
                              color: p.gold,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // C. التحدي الأمني اليومي
          ScaleTap(
            onTap: () {
              if (onOpenLesson != null) {
                onOpenLesson!(challengeHit.section, challengeHit.item);
              } else {
                onOpenSection(challengeHit.section, highlightItemId: challengeHit.item.id);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: p.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.stroke),
              ),
              child: Row(
                children: [
                  Icon(Icons.bolt_rounded, color: p.gold, size: 22),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.pulseDailyChallenge,
                          style: TextStyle(
                            color: p.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          challengeHit.item.copy(controller.isAr).point,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
