import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/custom_toggle_switch.dart';
import '../../core/widgets/nexaryx_markdown.dart';
import '../../core/widgets/priority_badge.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

enum _StatusFilter { all, remaining, completed, ignored }

enum _SortMode { defaultOrder, status, priority, alpha }

class SectionDetailScreen extends StatefulWidget {
  const SectionDetailScreen({
    super.key,
    required this.controller,
    required this.section,
    this.highlightItemId,
    required this.onInternalRoute,
    this.onOpenLesson,
    this.onCelebrate,
  });

  final AppController controller;
  final SecuritySection section;
  final String? highlightItemId;
  final void Function(String route) onInternalRoute;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final VoidCallback? onCelebrate;

  @override
  State<SectionDetailScreen> createState() => _SectionDetailScreenState();
}

class _SectionDetailScreenState extends State<SectionDetailScreen> {
  _StatusFilter _statusFilter = _StatusFilter.all;
  _SortMode _sortMode = _SortMode.defaultOrder;
  final Set<String> _enabledLevels = {'essential', 'optional', 'advanced'};

  bool get _hasActiveFilters =>
      _statusFilter != _StatusFilter.all ||
      _sortMode != _SortMode.defaultOrder ||
      _enabledLevels.length != 3;

  void _resetFilters() {
    setState(() {
      _statusFilter = _StatusFilter.all;
      _sortMode = _SortMode.defaultOrder;
      _enabledLevels
        ..clear()
        ..addAll(['essential', 'optional', 'advanced']);
    });
  }

  void _notifyLinkFailed() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.controller.strings.openLinkFailed)),
    );
  }

  List<ChecklistItem> _filteredItems() {
    final c = widget.controller;
    final list = widget.section.checklist.where((item) {
      final level = item.priority.toLowerCase();
      if (!_enabledLevels.contains(level)) return false;

      final ignored = c.isIgnored(item.id);
      final done = c.isCompleted(item.id);
      return switch (_statusFilter) {
        _StatusFilter.all => true,
        _StatusFilter.remaining => !ignored && !done,
        _StatusFilter.completed => done,
        _StatusFilter.ignored => ignored,
      };
    }).toList();

    switch (_sortMode) {
      case _SortMode.defaultOrder:
        break;
      case _SortMode.status:
        int rank(ChecklistItem i) => c.isCompleted(i.id)
            ? 0
            : c.isIgnored(i.id)
                ? 2
                : 1;
        list.sort((a, b) => rank(a).compareTo(rank(b)));
      case _SortMode.priority:
        list.sort((a, b) => a.priorityRank.compareTo(b.priorityRank));
      case _SortMode.alpha:
        list.sort((a, b) => a.copy(c.isAr).point.compareTo(b.copy(c.isAr).point));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final s = c.strings;
        final section = widget.section;
        final copy = section.copy(c.isAr);
        final st = c.sectionStats(section);
        final items = _filteredItems();

        return Scaffold(
          appBar: AppBar(
            title: Text(copy.title),
            actions: [
              PopupMenuButton<_SortMode>(
                tooltip: s.sortDefault,
                icon: Icon(Icons.sort_rounded, color: p.sub),
                initialValue: _sortMode,
                onSelected: (mode) => setState(() => _sortMode = mode),
                itemBuilder: (_) => [
                  PopupMenuItem(value: _SortMode.defaultOrder, child: Text(s.sortDefault)),
                  PopupMenuItem(value: _SortMode.status, child: Text(s.sortStatus)),
                  PopupMenuItem(value: _SortMode.priority, child: Text(s.sortPriority)),
                  PopupMenuItem(value: _SortMode.alpha, child: Text(s.sortAlpha)),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // Section header & progress card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GradientMedallion(
                            icon: sectionIconData(section.icon),
                            colors: p.sectionGradient(section.slug),
                            size: 50,
                            iconSize: 25,
                            radius: 15,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(copy.title, style: Theme.of(context).textTheme.titleLarge),
                                const SizedBox(height: 2),
                                Text(copy.description, style: TextStyle(color: p.sub, fontSize: 13)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: st.total == 0 ? 0 : st.done / st.total,
                          minHeight: 7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.sectionStats(st.done, st.total, st.percent, st.ignored),
                        style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      if (copy.intro.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: const EdgeInsets.only(bottom: 6),
                            initiallyExpanded: widget.highlightItemId == null,
                            title: Text(
                              s.introTitle,
                              style: TextStyle(
                                color: p.gold,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            children: [
                              NexaryxMarkdown(
                                data: copy.intro,
                                fontSize: 14,
                                onInternalRoute: widget.onInternalRoute,
                                onExternalFailed: _notifyLinkFailed,
                              ),
                              if (c.isAr && section.en.intro.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  title: Text(
                                    s.englishIntroRef,
                                    style: TextStyle(color: p.sub, fontSize: 12.5),
                                  ),
                                  children: [
                                    NexaryxMarkdown(
                                      data: section.en.intro,
                                      textDirection: TextDirection.ltr,
                                      fontSize: 13.5,
                                      onInternalRoute: widget.onInternalRoute,
                                      onExternalFailed: _notifyLinkFailed,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Status filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in [
                      (_StatusFilter.all, s.filterAll),
                      (_StatusFilter.remaining, s.filterRemaining),
                      (_StatusFilter.completed, s.filterCompleted),
                      (_StatusFilter.ignored, s.filterIgnored),
                    ]) ...[
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _statusFilter == entry.$1,
                        onSelected: (_) => setState(() => _statusFilter = entry.$1),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Priority filter chips
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final level in ['essential', 'optional', 'advanced'])
                    FilterChip(
                      label: Text(s.priorityLabel(level)),
                      selected: _enabledLevels.contains(level),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _enabledLevels.add(level);
                          } else {
                            _enabledLevels.remove(level);
                          }
                        });
                      },
                    ),
                  if (_hasActiveFilters)
                    TextButton.icon(
                      onPressed: _resetFilters,
                      icon: Icon(Icons.refresh_rounded, size: 16, color: p.gold),
                      label: Text(s.resetFilters, style: TextStyle(color: p.gold, fontSize: 12.5)),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Checklist items
              if (items.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.filter_list_off_rounded, color: p.sub, size: 36),
                        const SizedBox(height: 8),
                        Text(s.noFilteredItems, style: TextStyle(color: p.sub)),
                      ],
                    ),
                  ),
                )
              else
                for (final item in items) ...[
                  _ChecklistItemCard(
                    controller: c,
                    section: section,
                    item: item,
                    highlighted: item.id == widget.highlightItemId,
                    onInternalRoute: widget.onInternalRoute,
                    onOpenLesson: widget.onOpenLesson,
                    onExternalFailed: _notifyLinkFailed,
                    onCelebrate: widget.onCelebrate,
                  ),
                  const SizedBox(height: 10),
                ],

              // Useful resources & tools
              if (section.softwareLinks.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(s.usefulLinks, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < section.softwareLinks.length; i++) ...[
                        if (i > 0) const Divider(),
                        ListTile(
                          leading: Icon(Icons.open_in_new_rounded, color: p.gold, size: 20),
                          title: Text(
                            section.softwareLinks[i].title(c.isAr),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              LinkLauncher.hostLabel(section.softwareLinks[i].url),
                              style: TextStyle(color: p.sub, fontSize: 12.5),
                            ),
                          ),
                          onTap: () async {
                            final ok = await LinkLauncher.openExternal(section.softwareLinks[i].url);
                            if (!ok) _notifyLinkFailed();
                          },
                        ),
                      ],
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
}

class _ChecklistItemCard extends StatelessWidget {
  const _ChecklistItemCard({
    required this.controller,
    required this.section,
    required this.item,
    required this.highlighted,
    required this.onInternalRoute,
    this.onOpenLesson,
    required this.onExternalFailed,
    this.onCelebrate,
  });

  final AppController controller;
  final SecuritySection section;
  final ChecklistItem item;
  final bool highlighted;
  final void Function(String route) onInternalRoute;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final VoidCallback onExternalFailed;
  final VoidCallback? onCelebrate;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final copy = item.copy(controller.isAr);
    final ignored = controller.isIgnored(item.id);
    final completed = controller.isCompleted(item.id);
    final bookmarked = controller.isItemBookmarked(item.id);
    final accent = priorityColor(context, item.priority);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: completed
            ? accent.withValues(alpha: 0.09)
            : ignored
                ? p.track.withValues(alpha: 0.35)
                : highlighted
                    ? p.tint
                    : p.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlighted
              ? p.gold
              : completed
                  ? accent.withValues(alpha: 0.48)
                  : p.line,
          width: highlighted ? 1.8 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CustomToggleSwitch(
                  value: completed,
                  semanticLabel: copy.point,
                  onChanged: ignored
                      ? null
                      : (_) {
                          final wasDone = completed;
                          controller.toggleCompleted(item.id);
                          if (!wasDone) onCelebrate?.call();
                        },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.point,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: ignored || completed ? p.sub : p.text,
                          decoration: ignored || completed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PriorityBadge(priority: item.priority, strings: s, compact: true),
                          if (ignored)
                            Text(
                              s.ignoredTag,
                              style: TextStyle(color: p.sub, fontSize: 12),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                BookmarkBounceButton(
                  tooltip: bookmarked ? s.bookmarked : s.bookmark,
                  saved: bookmarked,
                  size: 21,
                  onToggle: () => controller.toggleItemBookmark(item.id),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 10, end: 6),
              child: NexaryxMarkdown(
                data: copy.details,
                fontSize: 14,
                onInternalRoute: onInternalRoute,
                onExternalFailed: onExternalFailed,
              ),
            ),
            if (controller.isAr && item.en.details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsetsDirectional.only(start: 10, end: 4),
                  childrenPadding: const EdgeInsetsDirectional.only(start: 10, end: 6, bottom: 6),
                  title: Text(
                    s.englishRef,
                    style: TextStyle(color: p.gold, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  children: [
                    NexaryxMarkdown(
                      data: item.en.details,
                      textDirection: TextDirection.ltr,
                      fontSize: 13.5,
                      onInternalRoute: onInternalRoute,
                      onExternalFailed: onExternalFailed,
                    ),
                  ],
                ),
              ),
            ],
            const Divider(),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (onOpenLesson != null)
                    TextButton.icon(
                      onPressed: () => onOpenLesson!(section, item),
                      icon: Icon(Icons.auto_stories_outlined, size: 17, color: p.gold),
                      label: Text(
                        s.readLesson,
                        style: TextStyle(color: p.gold, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      controller.toggleIgnored(item.id);
                    },
                    icon: Icon(
                      ignored ? Icons.visibility_rounded : Icons.visibility_off_outlined,
                      size: 17,
                      color: ignored ? p.gold : p.sub,
                    ),
                    label: Text(
                      ignored ? s.unignore : s.ignore,
                      style: TextStyle(
                        color: ignored ? p.gold : p.sub,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
