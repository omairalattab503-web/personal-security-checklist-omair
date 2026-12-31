import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_markdown.dart';
import '../../core/widgets/priority_badge.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

/// Editorial reading screen for any of the 258 educational items.
class LessonDetailScreen extends StatefulWidget {
  const LessonDetailScreen({
    super.key,
    required this.controller,
    required this.section,
    required this.item,
    required this.onInternalRoute,
    this.onCelebrate,
  });

  final AppController controller;
  final SecuritySection section;
  final ChecklistItem item;
  final void Function(String route) onInternalRoute;
  final VoidCallback? onCelebrate;

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Mark lesson viewed cleanly on post-frame so initState never triggers mid-build notify
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.markItemViewed(widget.item.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final s = c.strings;
        final secCopy = widget.section.copy(c.isAr);
        final itemCopy = widget.item.copy(c.isAr);
        final grad = p.sectionGradient(widget.section.slug);
        final completed = c.isCompleted(widget.item.id);
        final ignored = c.isIgnored(widget.item.id);
        final saved = c.isItemBookmarked(widget.item.id);
        final readMin = AppController.estimateReadingMinutes(itemCopy.details);
        final related = c.relatedLessons(widget.section, widget.item.id, limit: 4);

        return Scaffold(
          appBar: AppBar(
            title: Text(secCopy.title, overflow: TextOverflow.ellipsis),
            actions: [
              BookmarkBounceButton(
                saved: saved,
                tooltip: saved ? s.bookmarked : s.bookmark,
                onToggle: () => c.toggleItemBookmark(widget.item.id),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              // Editorial Hero Header
              StaggeredEntrance(
                index: 0,
                child: NexaryxCard(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [p.panel, p.lavender.withValues(alpha: p.brightness == Brightness.dark ? 0.5 : 0.7)],
                  ),
                  borderColor: p.stroke,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GradientMedallion(
                            icon: sectionIconData(widget.section.icon),
                            colors: grad,
                            size: 46,
                            iconSize: 22,
                            radius: 14,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                PriorityBadge(priority: widget.item.priority, strings: s, compact: true),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: p.line),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.schedule_rounded, size: 12.5, color: p.sub),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          s.readingTimeMin(readMin),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: p.sub, fontSize: 11.5, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        itemCopy.point,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        secCopy.title,
                        style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Main Lesson Body
              StaggeredEntrance(
                index: 1,
                child: NexaryxCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.shield_outlined, size: 18, color: p.gold),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              s.safetyRecommendation,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: NexaryxTheme.labelFontOf(context),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: p.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      NexaryxMarkdown(
                        data: itemCopy.details,
                        fontSize: 15.5,
                        onInternalRoute: widget.onInternalRoute,
                        onExternalFailed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.openLinkFailed)),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              if (c.isAr && widget.item.en.details.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                      title: Text(
                        s.englishRef,
                        style: TextStyle(color: p.gold, fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      children: [
                        NexaryxMarkdown(
                          data: widget.item.en.details,
                          textDirection: TextDirection.ltr,
                          fontSize: 14,
                          onInternalRoute: widget.onInternalRoute,
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Primary CTA & Ignore button
              LayoutBuilder(
                builder: (context, constraints) {
                  final ts = MediaQuery.textScalerOf(context).scale(1.0);
                  final stacked = constraints.maxWidth < 340 || ts >= 1.35;
                  final primaryBtn = NexaryxGradientButton(
                    expanded: true,
                    success: completed,
                    label: completed ? s.stepAlreadyCompleted : s.markStepCompleted,
                    icon: completed ? Icons.check_circle_rounded : Icons.check_rounded,
                    onPressed: ignored
                        ? null
                        : () {
                            final wasDone = completed;
                            HapticFeedback.mediumImpact();
                            c.toggleCompleted(widget.item.id);
                            if (!wasDone) widget.onCelebrate?.call();
                          },
                  );
                  final ignoreBtn = NexaryxSecondaryButton(
                    expanded: stacked,
                    label: ignored ? s.unignore : s.ignore,
                    icon: ignored ? Icons.visibility_rounded : Icons.visibility_off_outlined,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      c.toggleIgnored(widget.item.id);
                    },
                  );
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        primaryBtn,
                        const SizedBox(height: 10),
                        ignoreBtn,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: primaryBtn),
                      const SizedBox(width: 10),
                      ignoreBtn,
                    ],
                  );
                },
              ),

              if (related.isNotEmpty) ...[
                const SizedBox(height: 26),
                Text(s.relatedLessons, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                for (final hit in related) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ScaleTap(
                      onTap: () {
                        Navigator.of(context).pushReplacement(
                          FadeSlideRoute<void>(
                            builder: (_) => LessonDetailScreen(
                              controller: c,
                              section: hit.section,
                              item: hit.item,
                              onInternalRoute: widget.onInternalRoute,
                              onCelebrate: widget.onCelebrate,
                            ),
                          ),
                        );
                      },
                      child: NexaryxCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: c.isCompleted(hit.item.id) ? p.essential : grad.first,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                hit.item.copy(c.isAr).point,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                            ),
                            Icon(
                              c.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                              color: p.sub,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}
