import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'scam_watch_catalog.dart';
import 'threat_intel_models.dart';

/// Expandable, offline-first **Scam Watch (مرصد الاحتيال الرقمي)** library
/// featuring all 12 evergreen awareness entries with safe synthetic examples.
class ScamWatchScreen extends StatefulWidget {
  const ScamWatchScreen({
    super.key,
    required this.appController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
  });

  final AppController appController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;

  @override
  State<ScamWatchScreen> createState() => _ScamWatchScreenState();
}

class _ScamWatchScreenState extends State<ScamWatchScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  ThreatCategory? _category;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: widget.appController,
      builder: (context, _) {
        final s = widget.appController.strings;
        final isAr = widget.appController.isAr;
        final q = _query.trim().toLowerCase();
        final filtered = ScamWatchCatalog.all.where((e) {
          if (_category != null && e.category != _category) return false;
          if (q.isEmpty) return true;
          return '${e.titleAr} ${e.titleEn} ${e.summaryAr} ${e.summaryEn}'
              .toLowerCase()
              .contains(q);
        }).toList();

        final categories = ScamWatchCatalog.all.map((e) => e.category).toSet().toList();

        return Scaffold(
          appBar: AppBar(title: Text(s.p5ScamWatchTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.p5ScamEvergreenBadge, style: TextStyle(color: p.gold, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(s.p5ScamWatchSubtitle, style: TextStyle(color: p.sub, fontSize: 12.6, height: 1.45)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: s.p5SearchAlertsHint,
                  prefixIcon: Icon(Icons.search_rounded, color: p.gold),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          icon: Icon(Icons.close_rounded, color: p.sub),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(s.p5FilterAll),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(s.p5CategoryLabel(c.id)),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = _category == c ? null : c),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                NexaryxEmptyState(
                  icon: Icons.search_off_rounded,
                  title: s.p5NoAlertsMatch,
                )
              else
                for (final entry in filtered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ScaleTap(
                      onTap: () {
                        Navigator.of(context).push(
                          FadeSlideRoute<void>(
                            builder: (_) => _ScamEntryDetailScreen(
                              entry: entry,
                              appController: widget.appController,
                              onOpenSectionSlug: widget.onOpenSectionSlug,
                              onOpenCyberSosId: widget.onOpenCyberSosId,
                            ),
                          ),
                        );
                      },
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: entry.isSensitiveSafetyEntry ? p.advanced.withValues(alpha: 0.4) : p.line,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CyberelleArtBadge(
                              assetPath: entry.imageAsset ?? '',
                              size: 48,
                              radius: 13,
                              fallbackIcon: entry.category.icon,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(entry.title(isAr), style: Theme.of(context).textTheme.titleSmall),
                                  const SizedBox(height: 4),
                                  Text(
                                    entry.summary(isAr),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.45),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    s.p5CategoryLabel(entry.category.id),
                                    style: TextStyle(color: p.gold, fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                              color: p.sub,
                            ),
                          ],
                        ),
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

class _ScamEntryDetailScreen extends StatelessWidget {
  const _ScamEntryDetailScreen({
    required this.entry,
    required this.appController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
  });

  final ScamWatchEntry entry;
  final AppController appController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final isAr = appController.isAr;

    Widget bullets(String title, IconData icon, Color color, List<String> items) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: NexaryxCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 19),
                    const SizedBox(width: 8),
                    Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
                  ],
                ),
                const SizedBox(height: 8),
                for (final b in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
                        Expanded(child: Text(b, style: TextStyle(color: p.text, fontSize: 12.8, height: 1.5))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(entry.title(isAr), maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          NexaryxCard(
            padding: const EdgeInsets.all(16),
            borderColor: p.stroke,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.p5ScamEvergreenBadge, style: TextStyle(color: p.gold, fontSize: 11.2, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(entry.summary(isAr), style: TextStyle(color: p.text, fontSize: 13.5, height: 1.55)),
                const SizedBox(height: 8),
                Text('${s.p5VerifiedLabel(entry.lastReviewedDate)}', style: TextStyle(color: p.sub, fontSize: 11.4)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          NexaryxCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.p5ScamHowItBegins, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(entry.howItBegins(isAr), style: TextStyle(color: p.sub, fontSize: 12.8, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          bullets(s.p5WarningSigns, Icons.warning_amber_rounded, p.optional, entry.warningSigns(isAr)),
          NexaryxCard(
            padding: const EdgeInsets.all(14),
            borderColor: p.info.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.p5ScamSafeExample, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.info)),
                const SizedBox(height: 6),
                SelectableText(entry.example(isAr), style: TextStyle(color: p.text, fontSize: 12.8, height: 1.55)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          bullets(s.p5WhatToDo, Icons.check_circle_outline_rounded, p.essential, entry.protectiveActions(isAr)),
          bullets(s.p5WhatToAvoid, Icons.block_rounded, p.advanced, entry.whatToAvoid(isAr)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onOpenSectionSlug != null)
                OutlinedButton.icon(
                  onPressed: () => onOpenSectionSlug!(entry.relatedLessonSlug),
                  icon: const Icon(Icons.menu_book_outlined, size: 16),
                  label: Text(entry.relatedLessonSlug),
                ),
              if (onOpenCyberSosId != null)
                FilledButton.icon(
                  onPressed: () => onOpenCyberSosId!(entry.relatedCyberSosId),
                  icon: const Icon(Icons.emergency_outlined, size: 16),
                  label: Text(s.p5OpenCyberSos),
                ),
              if (entry.sourceUrl != null)
                OutlinedButton.icon(
                  onPressed: () => LinkLauncher.openExternal(entry.sourceUrl!),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(entry.sourceName ?? s.p5OpenSource),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
