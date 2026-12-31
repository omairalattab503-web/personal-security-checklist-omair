import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../core/widgets/priority_badge.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import '../settings/theme_studio.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenChecklistsTab,
    required this.onOpenSection,
    this.onCelebrate,
  });

  final AppController controller;
  final VoidCallback onOpenChecklistsTab;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final VoidCallback? onCelebrate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showBreakdown = false;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;
    final overall = c.overallStats;
    final nextStep = c.nextRecommendedStep;
    final rankIndex = c.securityRankIndex;

    final rankIcon = switch (rankIndex) {
      4 => Icons.workspace_premium_rounded,
      3 => Icons.verified_user_rounded,
      2 => Icons.shield_rounded,
      1 => Icons.explore_rounded,
      _ => Icons.auto_awesome_rounded,
    };

    return Scaffold(
      appBar: AppBar(
        title: const NexaryxLogo(size: 26),
        actions: [
          IconButton(
            tooltip: s.themeStudioTitle,
            onPressed: () => showThemeStudioSheet(context, c),
            icon: Icon(Icons.palette_outlined, color: p.gold),
          ),
          TextButton.icon(
            onPressed: c.toggleLanguage,
            icon: Icon(Icons.language_rounded, size: 17, color: p.sub),
            label: Text(
              c.isAr ? 'EN' : 'عربي',
              style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: s.theme,
            onPressed: c.toggleQuickTheme,
            icon: Icon(
              p.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              color: p.sub,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          final crossAxisCount = constraints.maxWidth >= 900 ? 3 : 2;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
            children: [
              // Animated Aurora Hero Card
              StaggeredEntrance(
                index: 0,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: p.stroke),
                    boxShadow: [
                      BoxShadow(
                        color: p.glowA.withValues(alpha: 0.16),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: AuroraBackdrop(
                    borderRadius: 24,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: p.gold.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: p.gold.withValues(alpha: 0.35)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.auto_awesome_rounded, size: 13, color: p.gold),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          s.eyebrow,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: p.gold,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  s.heroTitleLine1,
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                        fontFamily: NexaryxTheme.displayFontOf(context),
                                        fontSize: 28,
                                        color: p.text,
                                        fontWeight: FontWeight.w800,
                                        height: 1.25,
                                      ),
                                ),
                                ShaderMask(
                                  shaderCallback: (bounds) => LinearGradient(
                                    colors: p.heroGradient,
                                  ).createShader(bounds),
                                  child: Text(
                                    s.heroTitleLine2,
                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontFamily: NexaryxTheme.displayFontOf(context),
                                          fontSize: 28,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          height: 1.25,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.heroSummary(c.bundle.totalItems, c.bundle.sections.length),
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: p.sub,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    ScaleTap(
                                      onTap: () {
                                        if (nextStep != null) {
                                          widget.onOpenSection(
                                            nextStep.section,
                                            highlightItemId: nextStep.item.id,
                                          );
                                        } else {
                                          widget.onOpenChecklistsTab();
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          gradient: LinearGradient(
                                            colors: [p.goldBright, p.gold, p.accentSecondary],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: p.glowA.withValues(alpha: 0.35),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              c.isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                                              size: 18,
                                              color: p.onGold,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              s.startNow,
                                              style: TextStyle(
                                                color: p.onGold,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: widget.onOpenChecklistsTab,
                                      icon: const Icon(Icons.list_alt_rounded, size: 18),
                                      label: Text(s.fullChecklist),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (isWide) ...[
                            const SizedBox(width: 16),
                            Image.asset(
                              'assets/images/crest.webp',
                              width: 220,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Security Rank & Progress Card
              StaggeredEntrance(
                index: 1,
                child: Card(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                RadialProgress(percent: overall.percent, size: 84, strokeWidth: 7.5),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(999),
                                          gradient: LinearGradient(
                                            colors: [
                                              p.gold.withValues(alpha: 0.2),
                                              p.accentSecondary.withValues(alpha: 0.14),
                                            ],
                                          ),
                                          border: Border.all(color: p.stroke),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(rankIcon, size: 14, color: p.gold),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                s.securityRankLabel(rankIndex),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: p.gold,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        s.overallProgress,
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s.completedOfTotal(overall.done, overall.total),
                                        style: TextStyle(color: p.sub, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: s.progressDetails,
                                  onPressed: () => setState(() => _showBreakdown = !_showBreakdown),
                                  icon: AnimatedRotation(
                                    turns: _showBreakdown ? 0.5 : 0,
                                    duration: const Duration(milliseconds: 240),
                                    child: Icon(Icons.keyboard_arrow_down_rounded, color: p.gold, size: 26),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                for (final entry in [
                                  ('Essential', p.essential),
                                  ('Optional', p.optional),
                                  ('Advanced', p.advanced),
                                ]) ...[
                                  Expanded(
                                    child: _PriorityBar(
                                      label: s.priorityLabel(entry.$1),
                                      stats: c.priorityStats(entry.$1),
                                      color: entry.$2,
                                    ),
                                  ),
                                  if (entry.$1 != 'Advanced') const SizedBox(width: 12),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        child: _showBreakdown
                            ? Column(
                                children: [
                                  const Divider(),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.progressDetails,
                                          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.gold),
                                        ),
                                        const SizedBox(height: 10),
                                        for (final section in c.bundle.sections)
                                          _SectionMiniRow(
                                            section: section,
                                            isAr: c.isAr,
                                            stats: c.sectionStats(section),
                                            colors: p.sectionGradient(section.slug),
                                            onTap: () => widget.onOpenSection(section),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Smart Next Recommended Step Card
              StaggeredEntrance(
                index: 2,
                child: nextStep != null
                    ? Card(
                        color: p.tint,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: p.stroke),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  GradientMedallion(
                                    icon: Icons.bolt_rounded,
                                    colors: [p.gold, p.accentSecondary],
                                    size: 30,
                                    iconSize: 17,
                                    radius: 9,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      s.nextStepTitle,
                                      style: TextStyle(
                                        color: p.gold,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  PriorityBadge(
                                    priority: nextStep.item.priority,
                                    strings: s,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                nextStep.item.copy(c.isAr).point,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                nextStep.section.copy(c.isAr).title,
                                style: TextStyle(color: p.sub, fontSize: 12.5),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  ScaleTap(
                                    onTap: () {
                                      HapticFeedback.mediumImpact();
                                      c.toggleCompleted(nextStep.item.id);
                                      widget.onCelebrate?.call();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        gradient: LinearGradient(colors: [p.goldBright, p.gold]),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_rounded, size: 17, color: p.onGold),
                                          const SizedBox(width: 6),
                                          Text(
                                            s.markDone,
                                            style: TextStyle(
                                              color: p.onGold,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton(
                                    onPressed: () => widget.onOpenSection(
                                      nextStep.section,
                                      highlightItemId: nextStep.item.id,
                                    ),
                                    child: Text(s.openSection),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    : Card(
                        color: p.tint,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              GradientMedallion(
                                icon: Icons.verified_rounded,
                                colors: [p.essential, p.info],
                                size: 44,
                                iconSize: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.allDoneTitle, style: Theme.of(context).textTheme.titleMedium),
                                    const SizedBox(height: 2),
                                    Text(s.allDoneSubtitle, style: TextStyle(color: p.sub, fontSize: 13)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),

              const SizedBox(height: 22),

              // Sections heading
              Row(
                children: [
                  Text(s.sectionsHeading, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.tint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.stroke),
                    ),
                    child: Text(
                      '${c.bundle.sections.length}',
                      style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Vibrant 12-Section Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: c.bundle.sections.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 174,
                ),
                itemBuilder: (context, index) {
                  final section = c.bundle.sections[index];
                  final copy = section.copy(c.isAr);
                  final st = c.sectionStats(section);
                  final grad = p.sectionGradient(section.slug);
                  return StaggeredEntrance(
                    index: 3 + (index % 6),
                    child: ScaleTap(
                      onTap: () => widget.onOpenSection(section),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  GradientMedallion(
                                    icon: sectionIconData(section.icon),
                                    colors: grad,
                                    size: 40,
                                    iconSize: 19,
                                    radius: 12,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: grad.first.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${st.percent}%',
                                      style: TextStyle(
                                        color: grad.first,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 11),
                              Text(
                                copy.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                copy.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.sub, fontSize: 12, height: 1.35),
                              ),
                              const Spacer(),
                              Text(
                                s.doneCountShort(st.done, st.total),
                                style: TextStyle(color: p.sub, fontSize: 11.5),
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: st.total == 0 ? 0 : st.done / st.total,
                                  color: grad.first,
                                  backgroundColor: p.track,
                                  minHeight: 5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PriorityBar extends StatelessWidget {
  const _PriorityBar({
    required this.label,
    required this.stats,
    required this.color,
  });

  final String label;
  final dynamic stats;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final done = stats.done as int;
    final total = stats.total as int;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '$done/$total',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.sub,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (_, val, __) => LinearProgressIndicator(
              value: val,
              minHeight: 5.5,
              color: color,
              backgroundColor: p.track,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionMiniRow extends StatelessWidget {
  const _SectionMiniRow({
    required this.section,
    required this.isAr,
    required this.stats,
    required this.colors,
    required this.onTap,
  });

  final SecuritySection section;
  final bool isAr;
  final dynamic stats;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final done = stats.done as int;
    final total = stats.total as int;
    final percent = stats.percent as int;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: colors.first, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: Text(
                section.copy(isAr).title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  color: colors.first,
                  backgroundColor: p.track,
                  minHeight: 5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 38,
              child: Text(
                '$percent%',
                textAlign: TextAlign.end,
                style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
