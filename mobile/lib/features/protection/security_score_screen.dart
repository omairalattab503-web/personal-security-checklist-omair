import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/radial_progress.dart';
import 'protection_controller.dart';
import 'protection_models.dart';

/// Transparent 0–100 Educational Self-Assessment Security Score screen.
class SecurityScoreScreen extends StatelessWidget {
  const SecurityScoreScreen({
    super.key,
    required this.protectionController,
    this.onOpenChecklist,
  });

  final ProtectionController protectionController;
  final ValueChanged<ProtectionCategoryId?>? onOpenChecklist;

  String _formatDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final pc = protectionController;

    return ListenableBuilder(
      listenable: Listenable.merge([pc, pc.appController]),
      builder: (context, _) {
        final s = pc.appController.strings;
        final isAr = pc.appController.isAr;
        final score = pc.securityScore;
        final history = pc.scoreHistory;
        final prev = history.previous;
        final delta = history.deltaFromPrevious;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.p3ScoreTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              // Overall score hero card
              NexaryxCard(
                padding: const EdgeInsets.all(18),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RadialProgress(
                          percent: score.overall,
                          size: 86,
                          strokeWidth: 8.5,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CyberelleArtBadge(
                                    assetPath: CyberelleAssets
                                        .achievementDigitalSafetyImprovement,
                                    size: 30,
                                    padding: 2,
                                    radius: 9,
                                    fallbackIcon: Icons.trending_up_rounded,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${score.overall} / 100',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.p3ScoreEncouragement(score.overall),
                                style: TextStyle(
                                  color: p.sub,
                                  fontSize: 12.5,
                                  height: 1.45,
                                ),
                              ),
                              if (prev != null && delta != null) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    _Badge(
                                      label:
                                          '${s.p3ScorePreviousLabel}: ${prev.score}',
                                      color: p.sub,
                                    ),
                                    _Badge(
                                      label: delta >= 0 ? '+$delta' : '$delta',
                                      color: delta >= 0 ? p.essential : p.optional,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.lavender.withValues(
                            alpha: p.brightness == Brightness.dark ? 0.35 : 0.6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.stroke),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded, size: 17, color: p.gold),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.p3ScoreDisclaimer,
                              style: TextStyle(
                                color: p.sub,
                                fontSize: 11.6,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Category breakdown
              Text(
                s.p3CategoriesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final b in score.categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onOpenChecklist == null
                        ? null
                        : () => onOpenChecklist!(b.category.id),
                    child: NexaryxCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(b.category.icon, size: 20, color: p.gold),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  b.category.title(isAr),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${b.score}/100',
                                style: TextStyle(
                                  color: b.isStrong
                                      ? p.essential
                                      : b.needsFocus
                                          ? p.optional
                                          : p.sub,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: b.score / 100.0,
                              minHeight: 6,
                              color: b.isStrong
                                  ? p.essential
                                  : b.needsFocus
                                      ? p.optional
                                      : p.gold,
                              backgroundColor: p.track,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _Badge(
                                label: s.p3WeightBadge(b.weight),
                                color: p.info,
                              ),
                              Text(
                                '${b.stats.completed}/${b.stats.applicable} ${s.p3ChecklistCompletedLabel}',
                                style: TextStyle(color: p.sub, fontSize: 11.2),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 12),

              // Strengths
              Text(
                s.p3ScoreStrengthsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: score.strengths.isEmpty
                    ? Text(
                        s.p3ScoreNoStrengths,
                        style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final st in score.strengths)
                            _Badge(
                              label: '${st.category.title(isAr)} (${st.score}%)',
                              color: p.essential,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),

              // Weaknesses
              Text(
                s.p3ScoreWeaknessesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: score.weaknesses.isEmpty
                    ? Row(
                        children: [
                          const CyberelleEmptyArt(
                            assetPath: CyberelleAssets.emptyNoRecommendations,
                            fallbackIcon: Icons.verified_rounded,
                            size: 48,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.p3ScoreNoWeaknesses,
                              style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
                            ),
                          ),
                        ],
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final w in score.weaknesses)
                            _Badge(
                              label: '${w.category.title(isAr)} (${w.score}%)',
                              color: p.optional,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),

              // Top recommended improvements
              if (score.recommendations.isNotEmpty) ...[
                Text(
                  s.p3ScoreRecommendationsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final rec in score.recommendations.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onOpenChecklist == null
                          ? null
                          : () => onOpenChecklist!(rec.category.id),
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.arrow_circle_up_rounded,
                              color: p.gold,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rec.item.title(isAr),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    rec.category.title(isAr),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.sub, fontSize: 11.2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            _Badge(
                              label: s.p3EstimatedGain(rec.estimatedScoreGain),
                              color: p.essential,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],

              // Score history
              Text(
                s.p3ScoreHistoryTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: history.entries.isEmpty
                    ? Text(
                        s.p3ScoreHistoryEmpty,
                        style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
                      )
                    : Column(
                        children: [
                          for (final e in history.entries.take(8))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _formatDate(e.timestamp),
                                      style: TextStyle(
                                        fontFamily: NexaryxTheme.monoFamily,
                                        color: p.sub,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${e.completedItems}/${e.applicableItems}',
                                    style: TextStyle(color: p.sub, fontSize: 12),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    '${e.score}/100',
                                    style: TextStyle(
                                      color: p.gold,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),

              // Transparent formula explanation
              NexaryxCard(
                padding: EdgeInsets.zero,
                child: Material(
                  type: MaterialType.transparency,
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    title: Text(
                      s.p3ScoreFormulaTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    children: [
                      Text(
                        s.p3ScoreFormulaBody,
                        style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.55),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
