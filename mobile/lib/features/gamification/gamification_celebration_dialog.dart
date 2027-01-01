import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/design_system.dart';
import 'gamification_models.dart';

/// Displays a concise, theme-aware celebration dialog on level-up or badge unlock.
Future<void> showGamificationCelebration({
  required BuildContext context,
  required GamificationRewardEvent event,
  required AppStrings strings,
}) {
  final p = NexaryxPalette.of(context);
  final isAr = strings.isAr;

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          GradientMedallion(
            icon: event.newLevel != null
                ? event.newLevel!.icon
                : Icons.workspace_premium_rounded,
            colors: p.heroGradient,
            size: 40,
            iconSize: 21,
            radius: 12,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              event.newLevel != null
                  ? strings.celebrationLevelUpTitle
                  : strings.celebrationBadgeTitle,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (event.newLevel != null) ...[
            Text(
              '${strings.levelLabel(event.newLevel!.level)} — ${event.newLevel!.title(isAr)}',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(color: p.gold),
            ),
            const SizedBox(height: 8),
          ],
          for (final badge in event.unlockedBadges)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(badge.icon, color: p.gold, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          badge.title(isAr),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          badge.description(isAr),
                          style: TextStyle(color: p.sub, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (event.xpDelta > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                strings.xpBadge(event.xpDelta),
                style: TextStyle(color: p.essential, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(strings.celebrationContinue),
        ),
      ],
    ),
  );
}
