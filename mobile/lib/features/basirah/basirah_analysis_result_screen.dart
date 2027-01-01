import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'basirah_analysis_models.dart';

/// Structured visual security assessment report for Message, URL, Situation,
/// Screenshot, and offline Educational Scenario analyses.
///
/// Accessibility invariant: never relies on color alone — every verdict pairs
/// an icon, text label, risk pill, and transparent limitations.
class BasirahAnalysisResultScreen extends StatelessWidget {
  const BasirahAnalysisResultScreen({
    super.key,
    required this.report,
    required this.strings,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
  });

  final BasirahAnalysisReport report;
  final AppStrings strings;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;

  (IconData, Color) _verdictVisual(NexaryxPalette p, AnalysisVerdict v) =>
      switch (v) {
        AnalysisVerdict.knownMalicious => (Icons.gpp_bad_rounded, p.advanced),
        AnalysisVerdict.highRiskIndicators => (Icons.warning_amber_rounded, p.advanced),
        AnalysisVerdict.likelySuspicious => (Icons.report_problem_outlined, p.optional),
        AnalysisVerdict.needsVerification => (Icons.manage_search_rounded, p.info),
        AnalysisVerdict.noObviousIndicators => (Icons.verified_outlined, p.essential),
        AnalysisVerdict.reputationUnavailable => (Icons.cloud_off_rounded, p.sub),
        AnalysisVerdict.insufficientInfo => (Icons.help_outline_rounded, p.sub),
      };

  Color _riskColor(NexaryxPalette p, AnalysisRiskLevel r) => switch (r) {
        AnalysisRiskLevel.critical || AnalysisRiskLevel.high => p.advanced,
        AnalysisRiskLevel.medium => p.optional,
        AnalysisRiskLevel.low => p.essential,
        AnalysisRiskLevel.unknown => p.sub,
      };

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = strings;
    final isAr = s.isAr;
    final (verdictIcon, verdictColor) = _verdictVisual(p, report.verdict);
    final riskColor = _riskColor(p, report.riskLevel);
    final url = report.urlInspection;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.p4ReportTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          // 1. Verdict & Risk Hero Card
          NexaryxCard(
            padding: const EdgeInsets.all(16),
            borderColor: verdictColor.withValues(alpha: 0.55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradientMedallion(
                      icon: verdictIcon,
                      colors: [verdictColor, p.goldDeep],
                      size: 46,
                      iconSize: 23,
                      radius: 14,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.p4VerdictLabel(report.verdict.name),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: verdictColor),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _Pill(
                                icon: Icons.shield_outlined,
                                label: s.p4RiskLabel(report.riskLevel.name),
                                color: riskColor,
                              ),
                              _Pill(
                                icon: Icons.category_outlined,
                                label: s.p4ThreatCategoryLabel(
                                  report.threatCategory.name,
                                ),
                                color: p.info,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _Pill(
                      icon: report.fromOfflineScenario
                          ? Icons.school_outlined
                          : report.isAiEnhanced
                              ? Icons.auto_awesome_rounded
                              : Icons.security_rounded,
                      label: report.fromOfflineScenario
                          ? s.p4OfflineExampleBadge
                          : report.isAiEnhanced
                              ? s.p4AiEnhancedBadge
                              : s.p4LocalOnlyBadge,
                      color: p.gold,
                    ),
                    if (report.redactionsCount > 0)
                      _Pill(
                        icon: Icons.privacy_tip_outlined,
                        label: s.p4RedactionBadge(report.redactionsCount),
                        color: p.essential,
                      ),
                    if (report.promptInjectionDetected)
                      _Pill(
                        icon: Icons.gpp_maybe_rounded,
                        label: s.p4PromptInjectionBadge,
                        color: p.optional,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  report.summary,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 13.5,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  report.confidenceDescription,
                  style: TextStyle(color: p.sub, fontSize: 11.8, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Local URL Structural Inspection Card (when present)
          if (url != null)
            _SectionCard(
              title: s.p4SectionUrlInspection,
              icon: Icons.link_rounded,
              color: p.info,
              children: [
                if (url.sanitizedUrl.isNotEmpty)
                  SelectableText(
                    url.sanitizedUrl,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: NexaryxTheme.monoFamily,
                      fontSize: 11.6,
                      color: p.text,
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _Pill(
                      icon: url.hasHttps
                          ? Icons.lock_outline_rounded
                          : Icons.lock_open_rounded,
                      label: url.hasHttps ? 'HTTPS' : 'HTTP / Other',
                      color: url.hasHttps ? p.essential : p.optional,
                    ),
                    if (url.hasPunycode)
                      _Pill(icon: Icons.translate_rounded, label: 'Punycode', color: p.advanced),
                    if (url.isIpHost)
                      _Pill(icon: Icons.dns_outlined, label: 'IP Host', color: p.optional),
                    if (url.isShortener)
                      _Pill(icon: Icons.short_text_rounded, label: 'Shortener', color: p.optional),
                    if (url.hasUserInfoAtSign)
                      _Pill(icon: Icons.alternate_email_rounded, label: '@ Trick', color: p.advanced),
                    if (url.lookalikeTarget != null)
                      _Pill(
                        icon: Icons.content_copy_rounded,
                        label: 'Lookalike: ${url.lookalikeTarget}',
                        color: p.advanced,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  url.reputationResult.note(isAr),
                  style: TextStyle(color: p.sub, fontSize: 12, height: 1.45),
                ),
              ],
            ),

          // 3. Evidence
          if (report.evidence.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionEvidence,
              icon: Icons.format_quote_rounded,
              color: p.gold,
              items: report.evidence,
            ),

          // 4. Red Flags
          if (report.suspiciousIndicators.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionIndicators,
              icon: Icons.flag_outlined,
              color: p.optional,
              items: report.suspiciousIndicators,
            ),

          // 5. Why It Is Suspicious
          if (report.explanations.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionWhy,
              icon: Icons.psychology_alt_outlined,
              color: p.info,
              items: report.explanations,
            ),

          // 6. Immediate Actions
          if (report.immediateActions.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionImmediate,
              icon: Icons.check_circle_outline_rounded,
              color: p.essential,
              items: report.immediateActions,
            ),

          // 7. What Not To Do
          if (report.actionsToAvoid.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionAvoid,
              icon: Icons.block_rounded,
              color: p.advanced,
              items: report.actionsToAvoid,
            ),

          // 8. Safe Verification
          if (report.verificationSteps.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionVerify,
              icon: Icons.verified_user_outlined,
              color: p.info,
              items: report.verificationSteps,
            ),

          // 9. Recommended Next Step
          _SectionCard(
            title: s.p4SectionNextStep,
            icon: Icons.directions_rounded,
            color: p.gold,
            children: [
              Text(
                report.recommendedNextStep,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
              if (report.cyberSosRoute != null && onOpenCyberSosId != null) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => onOpenCyberSosId!(report.cyberSosRoute!),
                  icon: const Icon(Icons.emergency_outlined, size: 17),
                  label: Text(
                    s.p4OpenCyberSosAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),

          // 10. Related CYBERELLE Resources
          if (report.relatedLearningResources.isNotEmpty)
            _SectionCard(
              title: s.p4SectionResources,
              icon: Icons.menu_book_rounded,
              color: p.goldDeep,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ref in report.relatedLearningResources)
                      ActionChip(
                        avatar: Icon(
                          ref.kind == 'sos'
                              ? Icons.emergency_outlined
                              : Icons.menu_book_outlined,
                          size: 16,
                          color: ref.kind == 'sos' ? p.advanced : p.gold,
                        ),
                        label: Text(
                          ref.title(isAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () {
                          if (ref.kind == 'sos') {
                            onOpenCyberSosId?.call(ref.id);
                          } else {
                            onOpenSectionSlug?.call(ref.id);
                          }
                        },
                      ),
                  ],
                ),
              ],
            ),

          // 11. Transparent Limitations
          if (report.limitations.isNotEmpty)
            _BulletSectionCard(
              title: s.p4SectionLimitations,
              icon: Icons.info_outline_rounded,
              color: p.sub,
              items: report.limitations,
            ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _BulletSectionCard extends StatelessWidget {
  const _BulletSectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return _SectionCard(
      title: title,
      icon: icon,
      color: color,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                Expanded(
                  child: Text(
                    item,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 12.8,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10.6,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
