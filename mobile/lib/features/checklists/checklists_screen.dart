import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/priority_badge.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

class ChecklistsScreen extends StatefulWidget {
  const ChecklistsScreen({
    super.key,
    required this.controller,
    required this.onOpenSection,
  });

  final AppController controller;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;

  @override
  State<ChecklistsScreen> createState() => _ChecklistsScreenState();
}

class _ChecklistsScreenState extends State<ChecklistsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;
    final trimmed = _query.trim();
    final isSearching = trimmed.isNotEmpty;
    final matchedSections = c.searchSections(trimmed);
    final matchedItems = isSearching ? c.searchItems(trimmed) : const [];

    return Scaffold(
      appBar: AppBar(title: Text(s.tabChecklists)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: s.searchAllHint,
                prefixIcon: Icon(Icons.search_rounded, color: p.sub),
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
          Expanded(
            child: isSearching
                ? _buildSearchResults(context, matchedSections, matchedItems)
                : _buildAccordionList(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    List<SecuritySection> sections,
    List<dynamic> items,
  ) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;

    if (sections.isEmpty && items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded, size: 48, color: p.sub),
              const SizedBox(height: 12),
              Text(s.noResults, style: TextStyle(color: p.sub, fontSize: 15)),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                child: Text(s.clearSearch),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
      children: [
        if (sections.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '${s.matchingSections} (${sections.length})',
              style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
          for (final section in sections) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: GradientMedallion(
                  icon: sectionIconData(section.icon),
                  colors: p.sectionGradient(section.slug),
                  size: 42,
                  iconSize: 20,
                  radius: 12,
                ),
                title: Text(section.copy(c.isAr).title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  section.copy(c.isAr).description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.sub, fontSize: 12.5),
                ),
                trailing: Icon(
                  c.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                  color: p.sub,
                ),
                onTap: () => widget.onOpenSection(section),
              ),
            ),
          ],
        ],
        if (items.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Text(
              '${s.matchingItems} (${items.length})',
              style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
          for (final hit in items) ...[
            Builder(
              builder: (_) {
                final section = hit.section as SecuritySection;
                final item = hit.item as ChecklistItem;
                final ignored = c.isIgnored(item.id);
                final done = c.isCompleted(item.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    leading: Checkbox(
                      value: done,
                      onChanged: ignored
                          ? null
                          : (_) {
                              HapticFeedback.selectionClick();
                              c.toggleCompleted(item.id);
                            },
                    ),
                    title: Text(
                      item.copy(c.isAr).point,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: done || ignored ? TextDecoration.lineThrough : null,
                        color: done || ignored ? p.sub : p.text,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              section.copy(c.isAr).title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.sub, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PriorityBadge(priority: item.priority, strings: s, compact: true),
                        ],
                      ),
                    ),
                    onTap: () => widget.onOpenSection(section, highlightItemId: item.id),
                  ),
                );
              },
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildAccordionList(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
      itemCount: c.bundle.sections.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final section = c.bundle.sections[index];
        final copy = section.copy(c.isAr);
        final st = c.sectionStats(section);
        final grad = p.sectionGradient(section.slug);
        return StaggeredEntrance(
          index: index % 6,
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                leading: GradientMedallion(
                  icon: sectionIconData(section.icon),
                  colors: grad,
                  size: 42,
                  iconSize: 21,
                  radius: 12,
                ),
                title: Text(
                  copy.title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.doneCountShort(st.done, st.total),
                            style: TextStyle(color: p.sub, fontSize: 12),
                          ),
                          Text(
                            '${st.percent}%',
                            style: TextStyle(color: grad.first, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: st.total == 0 ? 0 : st.done / st.total,
                          color: grad.first,
                          backgroundColor: p.track,
                          minHeight: 4.5,
                        ),
                      ),
                    ],
                  ),
                ),
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          copy.description,
                          style: TextStyle(color: p.sub, fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => widget.onOpenSection(section),
                        icon: Icon(
                          c.isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                          size: 16,
                          color: grad.first,
                        ),
                        label: Text(
                          s.viewDetails,
                          style: TextStyle(color: grad.first, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (final item in section.checklist) ...[
                    _QuickCheckRow(
                      item: item,
                      isAr: c.isAr,
                      ignored: c.isIgnored(item.id),
                      completed: c.isCompleted(item.id),
                      ignoredTag: s.ignoredTag,
                      onToggle: () {
                        HapticFeedback.selectionClick();
                        c.toggleCompleted(item.id);
                      },
                      onOpen: () => widget.onOpenSection(section, highlightItemId: item.id),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuickCheckRow extends StatelessWidget {
  const _QuickCheckRow({
    required this.item,
    required this.isAr,
    required this.ignored,
    required this.completed,
    required this.ignoredTag,
    required this.onToggle,
    required this.onOpen,
  });

  final ChecklistItem item;
  final bool isAr;
  final bool ignored;
  final bool completed;
  final String ignoredTag;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: completed,
              onChanged: ignored ? null : (_) => onToggle(),
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Text(
                ignored ? '${item.copy(isAr).point} $ignoredTag' : item.copy(isAr).point,
                style: TextStyle(
                  fontSize: 13.5,
                  color: completed || ignored ? p.sub : p.text,
                  decoration: completed || ignored ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
