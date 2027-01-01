import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/custom_toggle_switch.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/priority_badge.dart';
import '../../data/models/bundle_models.dart';
import '../../data/models/user_state.dart';
import '../../state/app_controller.dart';

enum _LibraryFilter { all, unread, completed, saved }

enum _LibrarySort { defaultOrder, priority, alpha }

/// Searchable, filterable Learning Library housing all 258 lessons and 12 categories.
class ChecklistsScreen extends StatefulWidget {
  const ChecklistsScreen({
    super.key,
    required this.controller,
    required this.onOpenSection,
    this.onOpenLesson,
    this.embedded = false,
  });

  final AppController controller;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final bool embedded;

  @override
  State<ChecklistsScreen> createState() => _ChecklistsScreenState();
}

class _ChecklistsScreenState extends State<ChecklistsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _showCategories = false;
  String? _selectedCategorySlug;
  _LibraryFilter _filter = _LibraryFilter.all;
  _LibrarySort _sort = _LibrarySort.defaultOrder;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SearchItemHit> _filteredLessons() {
    final c = widget.controller;
    final hits = c
        .searchItems(_query, limit: 300, categorySlug: _selectedCategorySlug)
        .where((hit) {
      return switch (_filter) {
        _LibraryFilter.all => true,
        _LibraryFilter.unread => !c.isItemViewed(hit.item.id),
        _LibraryFilter.completed => c.isCompleted(hit.item.id),
        _LibraryFilter.saved => c.isItemBookmarked(hit.item.id),
      };
    }).toList();

    switch (_sort) {
      case _LibrarySort.defaultOrder:
        break;
      case _LibrarySort.priority:
        hits.sort((a, b) => a.item.priorityRank.compareTo(b.item.priorityRank));
      case _LibrarySort.alpha:
        hits.sort(
          (a, b) => a.item.copy(c.isAr).point.compareTo(b.item.copy(c.isAr).point),
        );
    }
    return hits;
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final c = widget.controller;
    final s = c.strings;
    final isSearching = _query.trim().isNotEmpty;

    final sortButton = PopupMenuButton<_LibrarySort>(
      icon: Icon(Icons.sort_rounded, color: p.sub),
      initialValue: _sort,
      onSelected: (v) => setState(() => _sort = v),
      itemBuilder: (_) => [
        PopupMenuItem(value: _LibrarySort.defaultOrder, child: Text(s.sortDefault)),
        PopupMenuItem(value: _LibrarySort.priority, child: Text(s.sortPriority)),
        PopupMenuItem(value: _LibrarySort.alpha, child: Text(s.sortAlpha)),
      ],
    );

    final body = Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, widget.embedded ? 8 : 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: s.searchAllHint,
                        prefixIcon: Icon(Icons.search_rounded, color: p.gold),
                        suffixIcon: isSearching
                            ? IconButton(
                                tooltip: s.clearSearch,
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: Icon(Icons.close_rounded, color: p.sub),
                              )
                            : null,
                      ),
                    ),
                  ),
                  if (widget.embedded && !_showCategories) ...[
                    const SizedBox(width: 4),
                    sortButton,
                  ],
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(
                      '${s.viewModeLessons} (${c.bundle.totalItems})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(
                      '${s.viewModeCategories} (${c.bundle.sections.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_showCategories},
                onSelectionChanged: (sel) => setState(() => _showCategories = sel.first),
              ),
            ],
          ),
        ),
          if (!_showCategories) ...[
            // Category filter pills
            SizedBox(
              height: (44 * ts).roundToDouble(),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s.filterAll),
                      selected: _selectedCategorySlug == null,
                      onSelected: (_) => setState(() => _selectedCategorySlug = null),
                    ),
                  ),
                  for (final section in c.bundle.sections)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(section.copy(c.isAr).title),
                        selected: _selectedCategorySlug == section.slug,
                        onSelected: (_) => setState(
                          () => _selectedCategorySlug =
                              _selectedCategorySlug == section.slug ? null : section.slug,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Status filter pills
            SizedBox(
              height: (40 * ts).roundToDouble(),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final (mode, label) in [
                    (_LibraryFilter.all, s.filterAll),
                    (_LibraryFilter.unread, s.filterUnread),
                    (_LibraryFilter.completed, s.filterCompleted),
                    (_LibraryFilter.saved, s.filterSaved),
                  ])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(label, style: const TextStyle(fontSize: 12)),
                        selected: _filter == mode,
                        onSelected: (_) => setState(() => _filter = mode),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          Expanded(
            child: _showCategories
                ? _buildCategoriesList(context)
                : _buildLessonsList(context, _filteredLessons()),
          ),
        ],
      );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tabChecklists),
        actions: [
          if (!_showCategories) sortButton,
        ],
      ),
      body: body,
    );
  }

  Widget _buildLessonsList(BuildContext context, List<SearchItemHit> hits) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;

    if (hits.isEmpty) {
      return NexaryxEmptyState(
        icon: Icons.search_off_rounded,
        title: s.noResults,
        imageAsset: CyberelleAssets.emptyNoSearchResults,
        actionLabel: s.resetFilters,
        onAction: () {
          _searchController.clear();
          setState(() {
            _query = '';
            _selectedCategorySlug = null;
            _filter = _LibraryFilter.all;
          });
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
      itemCount: hits.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${s.matchingItems} (${hits.length})',
              style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          );
        }
        final hit = hits[idx - 1];
        final item = hit.item;
        final section = hit.section;
        final grad = p.sectionGradient(section.slug);
        final done = c.isCompleted(item.id);
        final viewed = c.isItemViewed(item.id);
        final saved = c.isItemBookmarked(item.id);
        final readMin = AppController.estimateReadingMinutes(item.copy(c.isAr).details);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ScaleTap(
            onTap: () {
              if (widget.onOpenLesson != null) {
                widget.onOpenLesson!(section, item);
              } else {
                widget.onOpenSection(section, highlightItemId: item.id);
              }
            },
            child: NexaryxCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              borderColor: done ? p.essential.withValues(alpha: 0.45) : p.line,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CustomToggleSwitch(
                    value: done,
                    semanticLabel: item.copy(c.isAr).point,
                    onChanged: c.isIgnored(item.id)
                        ? null
                        : (_) => c.toggleCompleted(item.id),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (!viewed) ...[
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(color: p.gold, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Expanded(
                              child: Text(
                                item.copy(c.isAr).point,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: done ? p.sub : p.text,
                                  decoration: done ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              section.copy(c.isAr).title,
                              style: TextStyle(color: grad.first, fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                            PriorityBadge(priority: item.priority, strings: s, compact: true),
                            Text(
                              s.readingTimeMin(readMin),
                              style: TextStyle(color: p.sub, fontSize: 11),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  BookmarkBounceButton(
                    saved: saved,
                    size: 20,
                    onToggle: () => c.toggleItemBookmark(item.id),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoriesList(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;
    final sections = c.searchSections(_query);

    if (sections.isEmpty) {
      return NexaryxEmptyState(
        icon: Icons.category_outlined,
        title: s.noResults,
        imageAsset: CyberelleAssets.emptyNoSearchResults,
        actionLabel: s.clearSearch,
        onAction: () {
          _searchController.clear();
          setState(() => _query = '');
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
      itemCount: sections.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final section = sections[index];
        final copy = section.copy(c.isAr);
        final st = c.sectionStats(section);
        final grad = p.sectionGradient(section.slug);
        return StaggeredEntrance(
          index: index % 6,
          child: ScaleTap(
            onTap: () => widget.onOpenSection(section),
            child: NexaryxCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  GradientMedallion(
                    icon: sectionIconData(section.icon),
                    colors: grad,
                    size: 46,
                    iconSize: 22,
                    radius: 14,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                copy.title,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                              ),
                            ),
                            Text(
                              '${st.percent}%',
                              style: TextStyle(color: grad.first, fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          copy.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.sub, fontSize: 12.5),
                        ),
                        const SizedBox(height: 8),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
