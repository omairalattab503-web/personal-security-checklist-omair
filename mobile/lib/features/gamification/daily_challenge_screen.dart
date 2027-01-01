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

/// Interactive Daily Cyber Challenge screen (100% offline, 1 reward per local calendar day).
class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({
    super.key,
    required this.appController,
    required this.gamificationController,
  });

  final AppController appController;
  final GamificationController gamificationController;

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  int? _pendingSelection;
  bool _submitting = false;

  Future<void> _submit() async {
    final choice = _pendingSelection;
    if (choice == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.gamificationController.submitDailyChallengeAnswer(choice);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.appController, widget.gamificationController]),
      builder: (context, _) {
        final p = NexaryxPalette.of(context);
        final s = widget.appController.strings;
        final isAr = appControllerIsAr;
        final gc = widget.gamificationController;
        final challenge = gc.todayChallenge;
        final result = gc.todayResult;
        final isCompleted = result != null;
        final options = challenge.options(isAr);
        final scenario = challenge.scenario(isAr);

        return Scaffold(
          appBar: AppBar(title: Text(s.dailyChallengeTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              // Challenge header card
              StaggeredEntrance(
                index: 0,
                child: NexaryxCard(
                  gradient: LinearGradient(colors: p.softGradient),
                  borderColor: p.stroke,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _TagPill(
                            icon: Icons.bolt_rounded,
                            label: s.dailyChallengeTypeLabel(challenge.type.name),
                            color: p.gold,
                          ),
                          _TagPill(
                            icon: Icons.category_outlined,
                            label: challenge.category(isAr),
                            color: p.deepPurple,
                          ),
                          _TagPill(
                            icon: Icons.calendar_today_rounded,
                            label: gc.todayDateKey,
                            color: p.sub,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const CyberelleArtBadge(
                            assetPath: CyberelleAssets.achievementDailyChallenge,
                            size: 48,
                            radius: 13,
                            fallbackIcon: Icons.bolt_rounded,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.dailyChallengeTotalCount(gc.completedDailyChallengesCount),
                              style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      if (isCompleted) ...[
                        const SizedBox(height: 8),
                        _TagPill(
                          icon: Icons.check_circle_rounded,
                          label: s.dailyChallengeCompletedBadge,
                          color: p.essential,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Optional scenario box
              if (scenario != null && scenario.trim().isNotEmpty) ...[
                NexaryxCard(
                  padding: const EdgeInsets.all(15),
                  borderColor: p.gold.withValues(alpha: 0.35),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.dailyChallengeScenarioLabel,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.labelFontOf(context),
                          color: p.gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        scenario,
                        style: TextStyle(color: p.text, fontSize: 14, height: 1.55),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Question card
              NexaryxCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      challenge.question(isAr),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < options.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ChallengeOptionTile(
                          text: options[i],
                          index: i,
                          isSelected: isCompleted
                              ? result.selectedIndex == i
                              : _pendingSelection == i,
                          isCorrect: i == challenge.correctIndex,
                          revealed: isCompleted,
                          onTap: isCompleted
                              ? null
                              : () => setState(() => _pendingSelection = i),
                        ),
                      ),
                    ],
                    if (!isCompleted) ...[
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _pendingSelection == null || _submitting ? null : _submit,
                          icon: _submitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 19),
                          label: Text(
                            '${s.dailyChallengeSubmitBtn} (+${XpScoringRules.dailyChallengeCompleted} XP)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Immediate feedback & educational explanation after completion
              if (isCompleted) ...[
                const SizedBox(height: 14),
                NexaryxCard(
                  padding: const EdgeInsets.all(16),
                  borderColor: (result.isCorrect ? p.essential : p.optional)
                      .withValues(alpha: 0.55),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            result.isCorrect
                                ? Icons.celebration_rounded
                                : Icons.lightbulb_outline_rounded,
                            color: result.isCorrect ? p.essential : p.optional,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              result.isCorrect
                                  ? s.dailyChallengeCorrectTitle
                                  : s.dailyChallengeIncorrectTitle,
                              style: TextStyle(
                                fontFamily: NexaryxTheme.displayFontOf(context),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: result.isCorrect ? p.essential : p.optional,
                              ),
                            ),
                          ),
                          if (result.xpAwarded > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: p.tint,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                s.xpBadge(result.xpAwarded),
                                style: TextStyle(
                                  color: p.gold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        challenge.explanation(isAr),
                        style: TextStyle(color: p.text, fontSize: 13.5, height: 1.6),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.dailyChallengeCompletedInfo,
                        style: TextStyle(color: p.sub, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  bool get appControllerIsAr => widget.appController.isAr;
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.panel.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeOptionTile extends StatelessWidget {
  const _ChallengeOptionTile({
    required this.text,
    required this.index,
    required this.isSelected,
    required this.isCorrect,
    required this.revealed,
    required this.onTap,
  });

  final String text;
  final int index;
  final bool isSelected;
  final bool isCorrect;
  final bool revealed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    Color border = p.line;
    Color bg = p.surface;
    IconData? icon;
    Color? iconColor;

    if (revealed) {
      if (isCorrect) {
        border = p.essential;
        bg = p.essential.withValues(alpha: 0.12);
        icon = Icons.check_circle_rounded;
        iconColor = p.essential;
      } else if (isSelected) {
        border = p.advanced;
        bg = p.advanced.withValues(alpha: 0.12);
        icon = Icons.cancel_rounded;
        iconColor = p.advanced;
      }
    } else if (isSelected) {
      border = p.gold;
      bg = p.tint;
      icon = Icons.radio_button_checked_rounded;
      iconColor = p.gold;
    } else {
      icon = Icons.radio_button_unchecked_rounded;
      iconColor = p.sub;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: border,
            width: isSelected || (revealed && isCorrect) ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.5,
                  height: 1.4,
                  fontWeight: isSelected || (revealed && isCorrect)
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 20, color: iconColor),
            ],
          ],
        ),
      ),
    );
  }
}
