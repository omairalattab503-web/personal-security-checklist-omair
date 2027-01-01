import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import '../basirah/basirah_analysis_models.dart' show AnalysisType;
import 'threat_intel_models.dart';
import 'threat_personalization_service.dart';
import 'threat_radar_controller.dart';

/// Editorial alert detail screen covering all 13 structured sections,
/// source attribution, related CYBERELLE actions, and BASIRAH AI hooks.
class ThreatDetailScreen extends StatefulWidget {
  const ThreatDetailScreen({
    super.key,
    required this.alert,
    required this.appController,
    required this.radarController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
    this.onOpenSafetyChecklist,
    this.onAskBasirah,
  });

  final ThreatAlert alert;
  final AppController appController;
  final ThreatRadarController radarController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;
  final VoidCallback? onOpenSafetyChecklist;
  final void Function(String promptContext, AnalysisType? analyzerMode)? onAskBasirah;

  @override
  State<ThreatDetailScreen> createState() => _ThreatDetailScreenState();
}

class _ThreatDetailScreenState extends State<ThreatDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.radarController.setRead(widget.alert.id, read: true);
    });
  }

  static String _fmt(DateTime dt) => dt.toIso8601String().split('T').first;

  Color _severityColor(NexaryxPalette p, ThreatSeverity sev) => switch (sev) {
        ThreatSeverity.critical || ThreatSeverity.high => p.advanced,
        ThreatSeverity.moderate => p.optional,
        ThreatSeverity.low => p.essential,
        ThreatSeverity.informational => p.info,
      };

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final a = widget.alert;
    final rc = widget.radarController;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appController, rc]),
      builder: (context, _) {
        final s = widget.appController.strings;
        final isAr = widget.appController.isAr;
        final saved = rc.isBookmarked(a.id);
        final read = rc.isRead(a.id);
        final sevColor = _severityColor(p, a.severity);
        final relevance = rc.relevanceFor(a);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.p5RadarTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: read ? s.p5MarkUnread : s.p5MarkRead,
                onPressed: () => rc.setRead(a.id, read: !read),
                icon: Icon(
                  read ? Icons.mark_email_read_outlined : Icons.mark_email_unread_outlined,
                  color: p.sub,
                ),
              ),
              IconButton(
                tooltip: saved ? s.bookmarked : s.bookmark,
                onPressed: () => rc.toggleBookmark(a.id),
                icon: Icon(
                  saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: saved ? p.gold : p.sub,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              // 1. Category, Severity, Content Type, Relevance badges
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _DetailPill(
                    label: s.p5SeverityLabel(a.severity.id),
                    color: sevColor,
                    icon: Icons.warning_amber_rounded,
                  ),
                  _DetailPill(
                    label: s.p5ContentTypeLabel(a.contentType.id),
                    color: p.gold,
                    icon: Icons.verified_outlined,
                  ),
                  _DetailPill(
                    label: s.p5CategoryLabel(a.category.id),
                    color: p.deepPurple,
                    icon: a.category.icon,
                  ),
                  _DetailPill(
                    label: s.p5RelevanceLabel(relevance.id),
                    color: p.info,
                    icon: Icons.tune_rounded,
                  ),
                  if (a.isExpired)
                    _DetailPill(
                      label: s.p5ExpiredBadge,
                      color: p.optional,
                      icon: Icons.history_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // 2. Hero Header with optional illustration
              NexaryxCard(
                padding: const EdgeInsets.all(16),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (a.imageAsset != null) ...[
                          CyberelleArtBadge(
                            assetPath: a.imageAsset!,
                            size: 54,
                            radius: 14,
                            fallbackIcon: a.category.icon,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            a.title(isAr),
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(height: 1.35),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      a.summary(isAr),
                      style: TextStyle(color: p.text, fontSize: 13.5, height: 1.55),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        Text(
                          '${s.p5SourceLabel}: ${a.sourceOrg}',
                          style: TextStyle(color: p.gold, fontSize: 11.8, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          s.p5PublishedLabel(_fmt(a.publishedAt)),
                          style: TextStyle(color: p.sub, fontSize: 11.5),
                        ),
                        Text(
                          s.p5VerifiedLabel(_fmt(a.lastVerifiedAt)),
                          style: TextStyle(color: p.sub, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. What happened / Who affected / Why it matters
              _SectionCard(title: s.p5WhatHappened, icon: Icons.info_outline_rounded, color: p.info, body: a.explanation(isAr)),
              if (a.whoAffected(isAr).isNotEmpty)
                _SectionCard(title: s.p5WhoAffected, icon: Icons.people_outline_rounded, color: p.deepPurple, body: a.whoAffected(isAr)),
              if (a.whyItMatters(isAr).isNotEmpty)
                _SectionCard(title: s.p5WhyItMatters, icon: Icons.priority_high_rounded, color: p.gold, body: a.whyItMatters(isAr)),

              if (a.affectedPlatforms.isNotEmpty) ...[
                NexaryxCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.p5AffectedPlatforms, style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final plat in a.affectedPlatforms)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: p.line),
                              ),
                              child: Text(
                                plat.toUpperCase(),
                                style: TextStyle(color: p.text, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 4. Warning signs, Actions, Avoid
              if (a.warningSigns(isAr).isNotEmpty)
                _BulletSectionCard(title: s.p5WarningSigns, icon: Icons.visibility_outlined, color: p.optional, bullets: a.warningSigns(isAr)),
              if (a.recommendedActions(isAr).isNotEmpty)
                _BulletSectionCard(title: s.p5WhatToDo, icon: Icons.check_circle_outline_rounded, color: p.essential, bullets: a.recommendedActions(isAr)),
              if (a.avoidActions(isAr).isNotEmpty)
                _BulletSectionCard(title: s.p5WhatToAvoid, icon: Icons.block_rounded, color: p.advanced, bullets: a.avoidActions(isAr)),

              // 5. Optional expandable technical details
              if (a.technicalDetails(isAr) != null || a.cveId != null) ...[
                NexaryxCard(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Material(
                    type: MaterialType.transparency,
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: Icon(Icons.terminal_rounded, color: p.sub, size: 20),
                      title: Text(s.p5TechnicalDetails, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      children: [
                        if (a.cveId != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text('CVE: ${a.cveId}', style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ),
                        if (a.cvssNote != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(a.cvssNote!, style: TextStyle(color: p.sub, fontSize: 12)),
                          ),
                        if (a.technicalDetails(isAr) != null)
                          Text(a.technicalDetails(isAr)!, style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.5)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 6. BASIRAH AI Contextual Actions (preserves consent & source attribution)
              if (widget.onAskBasirah != null) ...[
                NexaryxCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: p.stroke,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.psychology_rounded, color: p.gold, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s.p5AskBasirahTitle, style: Theme.of(context).textTheme.titleSmall)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(s.p5BasirahConsentHint, style: TextStyle(color: p.sub, fontSize: 11.4, height: 1.4)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (label, mode) in [
                            (s.p5AskBasirahExplain, AnalysisType.situation),
                            (s.p5AskBasirahProtect, AnalysisType.situation),
                            (s.p5AskBasirahAnalyzeMsg, AnalysisType.message),
                            (s.p5AskBasirahWhatNow, AnalysisType.situation),
                          ])
                            OutlinedButton(
                              onPressed: () {
                                final prompt = ThreatPersonalizationService.buildBasirahAlertPrompt(
                                  a,
                                  isAr: isAr,
                                  intent: label,
                                );
                                widget.onAskBasirah!(prompt, mode);
                              },
                              child: Text(label, style: const TextStyle(fontSize: 11.8)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 7. Related CYBERELLE Learning, Checklist & Cyber SOS
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.p5RelatedResources, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final slug in a.relatedLessonSlugs)
                          if (widget.onOpenSectionSlug != null)
                            OutlinedButton.icon(
                              onPressed: () => widget.onOpenSectionSlug!(slug),
                              icon: const Icon(Icons.menu_book_outlined, size: 16),
                              label: Text(slug, style: const TextStyle(fontSize: 11.8)),
                            ),
                        if (widget.onOpenSafetyChecklist != null && a.relatedChecklistIds.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: widget.onOpenSafetyChecklist,
                            icon: const Icon(Icons.checklist_rounded, size: 16),
                            label: Text(s.p3ChecklistTitle, style: const TextStyle(fontSize: 11.8)),
                          ),
                        if (widget.onOpenCyberSosId != null && a.relatedCyberSosId != null)
                          FilledButton.icon(
                            onPressed: () => widget.onOpenCyberSosId!(a.relatedCyberSosId!),
                            icon: const Icon(Icons.emergency_outlined, size: 16),
                            label: Text(s.p5OpenCyberSos, style: const TextStyle(fontSize: 11.8)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 8. Official Source Link & Public Summary Copy
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final ok = await LinkLauncher.openExternal(a.sourceUrl);
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: Text(s.p5OpenSource),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final text =
                          '${a.title(isAr)}\n\n${a.summary(isAr)}\n\n${s.p5SourceLabel}: ${a.sourceOrg}\n${a.sourceUrl}';
                      await Clipboard.setData(ClipboardData(text: text));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(s.p5SummaryCopied)));
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: Text(s.p5CopySummary),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.icon, required this.color, required this.body});
  final String title;
  final IconData icon;
  final Color color;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Padding(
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
            const SizedBox(height: 6),
            Text(body, style: TextStyle(color: p.sub, fontSize: 13, height: 1.55)),
          ],
        ),
      ),
    );
  }
}

class _BulletSectionCard extends StatelessWidget {
  const _BulletSectionCard({required this.title, required this.icon, required this.color, required this.bullets});
  final String title;
  final IconData icon;
  final Color color;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Padding(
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
            for (final b in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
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
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({required this.label, required this.color, required this.icon});
  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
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
