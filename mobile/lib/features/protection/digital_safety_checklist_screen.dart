import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../data/models/bundle_models.dart';
import 'protection_checklist_catalog.dart';
import 'protection_controller.dart';
import 'protection_models.dart';

enum _ChecklistStatusFilter { all, attention, unassessed, completed }

/// Interactive 32-item Personal Digital Safety Checklist.
///
/// Users explicitly mark each item after checking their own settings; the app
/// never inspects device settings silently or claims automatic verification.
class DigitalSafetyChecklistScreen extends StatefulWidget {
  const DigitalSafetyChecklistScreen({
    super.key,
    required this.protectionController,
    this.initialCategory,
    this.onOpenSection,
  });

  final ProtectionController protectionController;
  final ProtectionCategoryId? initialCategory;
  final void Function(SecuritySection section)? onOpenSection;

  @override
  State<DigitalSafetyChecklistScreen> createState() =>
      _DigitalSafetyChecklistScreenState();
}

class _DigitalSafetyChecklistScreenState
    extends State<DigitalSafetyChecklistScreen> {
  ProtectionCategoryId? _selectedCategory;
  _ChecklistStatusFilter _statusFilter = _ChecklistStatusFilter.all;
  final Set<String> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  Future<void> _confirmReassess() async {
    final s = widget.protectionController.appController.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.p3ChecklistReassessTitle),
        content: Text(s.p3ChecklistReassessBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.p3ChecklistReassessBtn),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.protectionController.resetChecklistForReassessment();
    }
  }

  List<SecurityChecklistItem> _filteredItems() {
    final pc = widget.protectionController;
    final base = _selectedCategory == null
        ? DigitalSafetyChecklistCatalog.all
        : DigitalSafetyChecklistCatalog.byCategory(_selectedCategory!);
    return base.where((item) {
      final st = pc.statusOf(item.id);
      return switch (_statusFilter) {
        _ChecklistStatusFilter.all => true,
        _ChecklistStatusFilter.attention => st.needsAttention,
        _ChecklistStatusFilter.unassessed => st == ChecklistItemStatus.unassessed,
        _ChecklistStatusFilter.completed => st == ChecklistItemStatus.completed,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final pc = widget.protectionController;

    return ListenableBuilder(
      listenable: Listenable.merge([pc, pc.appController]),
      builder: (context, _) {
        final s = pc.appController.strings;
        final isAr = pc.appController.isAr;
        final items = _filteredItems();
        final stats = _selectedCategory == null
            ? pc.overallChecklistStats
            : pc.categoryChecklistStats(_selectedCategory!);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.p3ChecklistTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: s.p3ChecklistReassessBtn,
                onPressed: _confirmReassess,
                icon: Icon(Icons.refresh_rounded, color: p.gold),
              ),
            ],
          ),
          body: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            itemCount: items.isEmpty ? 2 : items.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Progress summary card
                      NexaryxCard(
                        padding: const EdgeInsets.all(15),
                        borderColor: p.stroke,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _selectedCategory == null
                                        ? s.p3ChecklistTitle
                                        : ProtectionCategoriesCatalog.byId(
                                                _selectedCategory!)
                                            .title(isAr),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${stats.completionPercent}%',
                                  style: TextStyle(
                                    color: p.gold,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: stats.applicable == 0
                                    ? 0
                                    : (stats.completed / stats.applicable)
                                        .clamp(0.0, 1.0),
                                minHeight: 7,
                                color: p.gold,
                                backgroundColor: p.track,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _CountChip(
                                  label:
                                      '${s.p3ChecklistCompletedLabel}: ${stats.completed}',
                                  color: p.essential,
                                ),
                                _CountChip(
                                  label:
                                      '${s.p3ChecklistNeedsAttentionLabel}: ${stats.needsAttention}',
                                  color: p.optional,
                                ),
                                _CountChip(
                                  label:
                                      '${s.p3ChecklistUnassessedLabel}: ${stats.unassessed}',
                                  color: p.sub,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.p3ChecklistSelfReportNote,
                              style: TextStyle(
                                color: p.sub,
                                fontSize: 11.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Category filter strip
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: ChoiceChip(
                                label: Text(s.p3ChecklistAllFilter),
                                selected: _selectedCategory == null,
                                onSelected: (_) =>
                                    setState(() => _selectedCategory = null),
                              ),
                            ),
                            for (final cat in ProtectionCategoriesCatalog.all)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: 6),
                                child: ChoiceChip(
                                  label: Text(cat.title(isAr)),
                                  selected: _selectedCategory == cat.id,
                                  onSelected: (_) =>
                                      setState(() => _selectedCategory = cat.id),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Status filter strip
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text(s.p3ChecklistAllFilter),
                            selected: _statusFilter == _ChecklistStatusFilter.all,
                            onSelected: (_) => setState(
                                () => _statusFilter = _ChecklistStatusFilter.all),
                          ),
                          ChoiceChip(
                            label: Text(s.p3ChecklistNeedsAttentionLabel),
                            selected:
                                _statusFilter == _ChecklistStatusFilter.attention,
                            onSelected: (_) => setState(() =>
                                _statusFilter = _ChecklistStatusFilter.attention),
                          ),
                          ChoiceChip(
                            label: Text(s.p3ChecklistUnassessedLabel),
                            selected:
                                _statusFilter == _ChecklistStatusFilter.unassessed,
                            onSelected: (_) => setState(() =>
                                _statusFilter = _ChecklistStatusFilter.unassessed),
                          ),
                          ChoiceChip(
                            label: Text(s.p3ChecklistCompletedLabel),
                            selected:
                                _statusFilter == _ChecklistStatusFilter.completed,
                            onSelected: (_) => setState(() =>
                                _statusFilter = _ChecklistStatusFilter.completed),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              if (items.isEmpty) {
                return NexaryxCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const CyberelleEmptyArt(
                        assetPath: CyberelleAssets.emptyChecklistComplete,
                        fallbackIcon: Icons.filter_list_off_rounded,
                        size: 72,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.p3ChecklistEmptyFilter,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.sub, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              final item = items[index - 1];
              final status = pc.statusOf(item.id);
              final cat = ProtectionCategoriesCatalog.byId(item.categoryId);
              final expanded = _expandedIds.contains(item.id);
              final linkedSection = pc.sectionForSlug(item.linkedSectionSlug);

              final statusColor = switch (status) {
                ChecklistItemStatus.completed => p.essential,
                ChecklistItemStatus.needsReview => p.optional,
                ChecklistItemStatus.notCompleted => p.advanced,
                ChecklistItemStatus.notApplicable => p.sub,
                ChecklistItemStatus.unassessed => p.info,
              };
              final statusLabel = switch (status) {
                ChecklistItemStatus.completed => s.p3ChecklistCompletedLabel,
                ChecklistItemStatus.needsReview => s.p3ChecklistNeedsReviewLabel,
                ChecklistItemStatus.notCompleted => s.p3ChecklistNotCompletedLabel,
                ChecklistItemStatus.notApplicable =>
                  s.p3ChecklistNotApplicableLabel,
                ChecklistItemStatus.unassessed => s.p3ChecklistUnassessedLabel,
              };

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NexaryxCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: status == ChecklistItemStatus.completed
                      ? p.essential.withValues(alpha: 0.45)
                      : p.line,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            if (!_expandedIds.remove(item.id)) {
                              _expandedIds.add(item.id);
                            }
                          });
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                switch (status) {
                                  ChecklistItemStatus.completed =>
                                    Icons.check_circle_rounded,
                                  ChecklistItemStatus.needsReview =>
                                    Icons.rate_review_outlined,
                                  ChecklistItemStatus.notCompleted =>
                                    Icons.error_outline_rounded,
                                  ChecklistItemStatus.notApplicable =>
                                    Icons.remove_circle_outline_rounded,
                                  ChecklistItemStatus.unassessed =>
                                    Icons.radio_button_unchecked_rounded,
                                },
                                color: statusColor,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title(isAr),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontSize: 14),
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      _CountChip(
                                        label: statusLabel,
                                        color: statusColor,
                                      ),
                                      Text(
                                        cat.title(isAr),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.sub,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              expanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: p.sub,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Explicit 4-state user confirmation chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final option in [
                            (
                              ChecklistItemStatus.completed,
                              s.p3ChecklistCompletedLabel,
                              p.essential,
                            ),
                            (
                              ChecklistItemStatus.notCompleted,
                              s.p3ChecklistNotCompletedLabel,
                              p.advanced,
                            ),
                            (
                              ChecklistItemStatus.needsReview,
                              s.p3ChecklistNeedsReviewLabel,
                              p.optional,
                            ),
                            (
                              ChecklistItemStatus.notApplicable,
                              s.p3ChecklistNotApplicableLabel,
                              p.sub,
                            ),
                          ])
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                option.$2,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              selected: status == option.$1,
                              selectedColor: option.$3.withValues(alpha: 0.2),
                              onSelected: (_) =>
                                  pc.setItemStatus(item.id, option.$1),
                            ),
                        ],
                      ),

                      if (expanded) ...[
                        const Divider(height: 20),
                        Text(
                          item.explanation(isAr),
                          style: TextStyle(
                            color: p.text,
                            fontSize: 12.8,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.p3ChecklistWhyImportant,
                          style: TextStyle(
                            fontFamily: NexaryxTheme.labelFontOf(context),
                            color: p.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.importance(isAr),
                          style: TextStyle(
                            color: p.sub,
                            fontSize: 12.2,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.p3ChecklistHowTo,
                          style: TextStyle(
                            fontFamily: NexaryxTheme.labelFontOf(context),
                            color: p.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final step in item.instructions(isAr))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '• ',
                                  style: TextStyle(
                                    color: p.gold,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    step,
                                    style: TextStyle(
                                      color: p.sub,
                                      fontSize: 12.2,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (linkedSection != null &&
                            widget.onOpenSection != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () =>
                                  widget.onOpenSection!(linkedSection),
                              icon: Icon(
                                Icons.menu_book_rounded,
                                size: 16,
                                color: p.gold,
                              ),
                              label: Text(
                                '${s.p3ChecklistOpenLesson}: ${linkedSection.copy(isAr).title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.color});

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
          fontSize: 10.8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
