import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../core/widgets/priority_badge.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenChecklistsTab,
    required this.onOpenSection,
  });

  final AppController controller;
  final VoidCallback onOpenChecklistsTab;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;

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

    return Scaffold(
      appBar: AppBar(
        title: const NexaryxLogo(size: 26),
        actions: [
          TextButton.icon(
            onPressed: c.toggleLanguage,
            icon: Icon(Icons.language_rounded, size: 18, color: p.gold),
            label: Text(
              c.isAr ? 'EN' : 'عربي',
              style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: s.theme,
            onPressed: c.toggleQuickTheme,
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Hero card
              Container(
                decoration: BoxDecoration(
                  color: p.panel,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.stroke),
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [p.panel, p.tint],
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 1.5,
                                  color: p.gold,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    s.eyebrow,
                                    style: TextStyle(
                                      color: p.gold,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.heroTitleLine1,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    color: p.text,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                            ),
                            Text(
                              s.heroTitleLine2,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    color: p.gold,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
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
                                FilledButton.icon(
                                  onPressed: () {
                                    if (nextStep != null) {
                                      widget.onOpenSection(
                                        nextStep.section,
                                        highlightItemId: nextStep.item.id,
                                      );
                                    } else {
                                      widget.onOpenChecklistsTab();
                                    }
                                  },
                                  icon: Icon(
                                    c.isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                                  label: Text(s.startNow),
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
              const SizedBox(height: 16),

              // Overall progress overview card
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              RadialProgress(percent: overall.percent, size: 78, strokeWidth: 7),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.overallProgress,
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      s.completedOfTotal(overall.done, overall.total),
                                      style: TextStyle(color: p.sub, fontSize: 13.5),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: s.progressDetails,
                                onPressed: () => setState(() => _showBreakdown = !_showBreakdown),
                                icon: Icon(
                                  _showBreakdown
                                      ? Icons.expand_less_rounded
                                      : Icons.bar_chart_rounded,
                                  color: p.gold,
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
                    if (_showBreakdown) ...[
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
                            for (final section in c.bundle.sections) ...[
                              _SectionMiniRow(
                                section: section,
                                isAr: c.isAr,
                                stats: c.sectionStats(section),
                                onTap: () => widget.onOpenSection(section),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Smart next recommended step card
              if (nextStep != null)
                Card(
                  color: p.tint,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: p.stroke),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.bolt_rounded, color: p.gold, size: 19),
                            const SizedBox(width: 6),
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
                        const SizedBox(height: 8),
                        Text(
                          nextStep.item.copy(c.isAr).point,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          nextStep.section.copy(c.isAr).title,
                          style: TextStyle(color: p.sub, fontSize: 12.5),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.gold,
                                foregroundColor: p.onGold,
                              ),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                c.toggleCompleted(nextStep.item.id);
                              },
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: Text(s.markDone),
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
              else
                Card(
                  color: p.tint,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(Icons.verified_rounded, color: p.essential, size: 32),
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

              const SizedBox(height: 22),

              // Sections heading
              Row(
                children: [
                  Text(
                    s.sectionsHeading,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.tint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.stroke),
                    ),
                    child: Text(
                      '${c.bundle.sections.length}',
                      style: TextStyle(
                        color: p.gold,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Responsive sections grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: c.bundle.sections.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 170,
                ),
                itemBuilder: (context, index) {
                  final section = c.bundle.sections[index];
                  final copy = section.copy(c.isAr);
                  final st = c.sectionStats(section);
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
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
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: p.tint,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(color: p.stroke),
                                  ),
                                  child: Icon(
                                    sectionIconData(section.icon),
                                    color: p.gold,
                                    size: 20,
                                  ),
                                ),
                                Text(
                                  '${st.percent}%',
                                  style: TextStyle(
                                    color: p.gold,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  s.doneCountShort(st.done, st.total),
                                  style: TextStyle(color: p.sub, fontSize: 11.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: st.total == 0 ? 0 : st.done / st.total,
                                minHeight: 4.5,
                              ),
                            ),
                          ],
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
                style: TextStyle(fontSize: 11.5, color: p.sub, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 5,
            color: color,
            backgroundColor: p.track,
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
    required this.onTap,
  });

  final SecuritySection section;
  final bool isAr;
  final dynamic stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final done = stats.done as int;
    final total = stats.total as int;
    final percent = stats.percent as int;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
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
