import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/adaptive_artwork_card.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import '../basirah/basirah_controller.dart';
import '../threat_intel/threat_radar_controller.dart';
import 'cyber_sos_catalog.dart';
import 'cyber_sos_screen.dart';
import 'digital_safety_checklist_screen.dart';
import 'incident_workflow_screen.dart';
import 'protection_controller.dart';
import 'protection_models.dart';
import 'protection_secret_store.dart';
import 'protection_repository.dart';
import 'security_score_screen.dart';

/// Unified **TAB 04 — الحماية (Phase 3 Protection Center)**.
///
/// Combines:
/// - **My Security Score** (0–100 educational self-assessment)
/// - **Digital Safety Checklist** (32 user-confirmed actions across 6 categories)
/// - **Cyber SOS** (6 offline-first incident response workflows)
/// - Existing Phase 1/2 capabilities (`BASIRAH AI`, `Cyber Guardian`, 258-lesson library)
/// - Honestly keeps **`فحص أمان الروابط`** as `قريباً` (Phase 4 boundary).
class ProtectionCenterScreen extends StatefulWidget {
  const ProtectionCenterScreen({
    super.key,
    required this.controller,
    this.basirahController,
    this.protectionController,
    required this.onOpenSection,
    required this.onOpenLearningSubTab,
    required this.onOpenBasirahTab,
    required this.onOpenProfileTab,
    this.onOpenCyberSos,
    this.onOpenSafetyChecklist,
    this.onOpenSecurityScore,
    this.onOpenLinkCheck,
    this.threatRadarController,
    this.onOpenThreatRadar,
    this.onOpenScamWatch,
    this.onOpenPlatformSafety,
    this.onOpenNotificationCenter,
  });

  final AppController controller;
  final BasirahController? basirahController;
  final ProtectionController? protectionController;
  final void Function(SecuritySection section, {String? highlightItemId})
      onOpenSection;
  final ValueChanged<int> onOpenLearningSubTab;
  final VoidCallback onOpenBasirahTab;
  final VoidCallback onOpenProfileTab;
  final VoidCallback? onOpenCyberSos;
  final void Function({ProtectionCategoryId? initialCategory})?
      onOpenSafetyChecklist;
  final VoidCallback? onOpenSecurityScore;
  final VoidCallback? onOpenLinkCheck;
  final ThreatRadarController? threatRadarController;
  final VoidCallback? onOpenThreatRadar;
  final VoidCallback? onOpenScamWatch;
  final VoidCallback? onOpenPlatformSafety;
  final VoidCallback? onOpenNotificationCenter;

  @override
  State<ProtectionCenterScreen> createState() => _ProtectionCenterScreenState();
}

class _ProtectionCenterScreenState extends State<ProtectionCenterScreen> {
  ProtectionController? _ownedProtectionController;

  ProtectionController get _pc => widget.protectionController ??
      (_ownedProtectionController ??= ProtectionController(
        appController: widget.controller,
        repository:
            ProtectionRepository(secretStore: InMemoryProtectionSecretStore()),
      ));

  static const _quickProtectionSlugs = [
    'authentication',
    'mobile-devices',
    'social-media',
    'email',
  ];

  @override
  void dispose() {
    _ownedProtectionController?.dispose();
    super.dispose();
  }

  void _openSos() {
    if (widget.onOpenCyberSos != null) {
      widget.onOpenCyberSos!();
      return;
    }
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => CyberSosScreen(protectionController: _pc),
      ),
    );
  }

  void _openChecklist({ProtectionCategoryId? initialCategory}) {
    if (widget.onOpenSafetyChecklist != null) {
      widget.onOpenSafetyChecklist!(initialCategory: initialCategory);
      return;
    }
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => DigitalSafetyChecklistScreen(
          protectionController: _pc,
          initialCategory: initialCategory,
          onOpenSection: widget.onOpenSection,
        ),
      ),
    );
  }

  void _openScore() {
    if (widget.onOpenSecurityScore != null) {
      widget.onOpenSecurityScore!();
      return;
    }
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => SecurityScoreScreen(
          protectionController: _pc,
          onOpenChecklist: (cat) {
            Navigator.of(context).pop();
            _openChecklist(initialCategory: cat);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final pc = _pc;
    final quickSections = [
      for (final slug in _quickProtectionSlugs)
        if (widget.controller.bundle.sectionBySlug(slug) != null)
          widget.controller.bundle.sectionBySlug(slug)!,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, pc]),
      builder: (context, _) {
        final s = widget.controller.strings;
        final isAr = widget.controller.isAr;
        final overallLearning = widget.controller.overallStats;
        final rankIndex = widget.controller.securityRankIndex;
        final bioOn = widget.controller.biometricLockEnabled;
        final score = pc.securityScore;
        final checklistStats = score.overallStats;

        return Scaffold(
          appBar: AppBar(title: Text(s.protectionTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
            children: [
              // 1. Hero Indicator Card (My Security Score + Learning Awareness)
              StaggeredEntrance(
                index: 0,
                child: ScaleTap(
                  onTap: _openScore,
                  child: NexaryxCard(
                    padding: EdgeInsets.zero,
                    borderColor: p.stroke,
                    child: AuroraBackdrop(
                      borderRadius: 22,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                RadialProgress(
                                  percent: score.overall,
                                  size: 82,
                                  strokeWidth: 8,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.protectionIndicatorTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${s.p3ScoreTitle}: ${score.overall}/100',
                                        style: TextStyle(
                                          color: p.gold,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s.completedOfTotal(
                                          overallLearning.done,
                                          overallLearning.total,
                                        ),
                                        style: TextStyle(
                                          color: p.sub,
                                          fontSize: 12,
                                        ),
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
                                _StatusPill(
                                  icon: Icons.verified_user_rounded,
                                  label: s.securityRankLabel(rankIndex),
                                  color: p.gold,
                                ),
                                _StatusPill(
                                  icon: Icons.fingerprint_rounded,
                                  label: bioOn
                                      ? '${s.cgBadge}: ${s.protectionBiometricActive}'
                                      : '${s.cgBadge}: ${s.protectionBiometricInactive}',
                                  color: bioOn ? p.essential : p.sub,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.p3ScoreSubtitle,
                              style: TextStyle(
                                color: p.sub,
                                fontSize: 12.2,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 1b. Adaptive Educational Visual Intro (awareness artwork only — never claims live device safety)
              Builder(
                builder: (context) {
                  final protArt = VisualPresentationResolver.resolve(
                    themeId: widget.controller.themeId,
                    placement: ArtworkPlacement.protectionIntro,
                  );
                  return NexaryxCard(
                    padding: const EdgeInsets.all(12),
                    borderColor: p.line,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 68,
                          child: PortraitFocalFrame(
                            artwork: protArt,
                            borderRadius: 14,
                            padding: protArt.family == ArtworkFamily.neutral
                                ? const EdgeInsets.all(8)
                                : EdgeInsets.zero,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.adaptiveProtectionIntroTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: NexaryxTheme.displayFontOf(context),
                                  fontSize: 13.6,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.adaptiveProtectionIntroSubtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: NexaryxTheme.bodyFontOf(context),
                                  fontSize: 11.4,
                                  color: p.sub,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // 2. Primary Phase 3 Actions: Cyber SOS + Digital Safety Checklist
              StaggeredEntrance(
                index: 1,
                child: _ProtectionToolTile(
                  icon: Icons.emergency_outlined,
                  gradient: [p.advanced, p.goldDeep],
                  imageAsset: CyberelleAssets.protectionIncidentResponse,
                  title: s.protectionSosTitle,
                  subtitle: s.p3SosSubtitle,
                  trailingBadge: s.p3SosOfflineBadge,
                  badgeColor: p.essential,
                  onTap: _openSos,
                ),
              ),
              const SizedBox(height: 10),

              StaggeredEntrance(
                index: 2,
                child: _ProtectionToolTile(
                  icon: Icons.checklist_rounded,
                  gradient: p.heroGradient,
                  imageAsset: CyberelleAssets.protectionDigitalIdentity,
                  title: s.p3ChecklistTitle,
                  subtitle:
                      '${s.p3StatusCompleted}: ${checklistStats.completed} · ${s.p3StatusAttention}: ${checklistStats.needsAttention} · ${s.p3StatusUnassessed}: ${checklistStats.unassessed}',
                  trailingBadge: '${checklistStats.completionPercent}%',
                  badgeColor: p.gold,
                  onTap: () => _openChecklist(),
                ),
              ),
              const SizedBox(height: 10),

              StaggeredEntrance(
                index: 2,
                child: _ProtectionToolTile(
                  icon: Icons.insights_rounded,
                  gradient: [p.info, p.goldDeep],
                  title: s.p3ScoreTitle,
                  subtitle: s.p3ScoreEncouragement(score.overall),
                  trailingBadge: '${score.overall}/100',
                  badgeColor: p.info,
                  onTap: _openScore,
                ),
              ),
              const SizedBox(height: 10),

              // Phase 4 activated Link Safety Intelligence tool (no longer Coming Soon!)
              StaggeredEntrance(
                index: 2,
                child: _ProtectionToolTile(
                  icon: Icons.link_rounded,
                  gradient: [p.goldDeep, p.info],
                  title: s.protectionLinkCheckTitle,
                  subtitle: s.p4LinkCheckActiveSubtitle,
                  trailingBadge: s.p3SosOfflineBadge,
                  badgeColor: p.essential,
                  onTap: widget.onOpenLinkCheck ?? widget.onOpenBasirahTab,
                ),
              ),

              // Phase 5 Cyber Threat Radar entry inside Protection Center
              if (widget.onOpenThreatRadar != null) ...[
                const SizedBox(height: 10),
                StaggeredEntrance(
                  index: 3,
                  child: _ProtectionToolTile(
                    icon: Icons.radar_rounded,
                    gradient: p.brandGradient,
                    title: s.p5RadarTitle,
                    subtitle: s.p5RadarSubtitle,
                    trailingBadge: (widget.threatRadarController?.unreadNotificationCount ?? 0) > 0
                        ? '${widget.threatRadarController!.unreadNotificationCount} ${s.p5UnreadBadge}'
                        : s.p5OpenRadarBtn,
                    badgeColor: p.gold,
                    onTap: widget.onOpenThreatRadar!,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (widget.onOpenScamWatch != null)
                      ActionChip(
                        avatar: Icon(Icons.warning_amber_rounded, size: 15, color: p.optional),
                        label: Text(s.p5ScamWatchTitle, style: const TextStyle(fontSize: 11.5)),
                        onPressed: widget.onOpenScamWatch,
                      ),
                    if (widget.onOpenPlatformSafety != null)
                      ActionChip(
                        avatar: Icon(Icons.forum_outlined, size: 15, color: p.deepPurple),
                        label: Text(s.p5PlatformSafetyTitle, style: const TextStyle(fontSize: 11.5)),
                        onPressed: widget.onOpenPlatformSafety,
                      ),
                    if (widget.onOpenNotificationCenter != null)
                      ActionChip(
                        avatar: Icon(Icons.notifications_outlined, size: 15, color: p.gold),
                        label: Text(s.p5NotificationCenterTitle, style: const TextStyle(fontSize: 11.5)),
                        onPressed: widget.onOpenNotificationCenter,
                      ),
                  ],
                ),
              ],

              // 3. Six Protection Categories Grid with honest status
              const SizedBox(height: 22),
              Text(
                s.p3CategoriesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final b in score.categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ScaleTap(
                    onTap: () => _openChecklist(initialCategory: b.category.id),
                    child: NexaryxCard(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CyberelleArtBadge(
                                assetPath: CyberelleAssets.protectionCategory(
                                  b.category.id,
                                ),
                                size: 40,
                                radius: 11,
                                fallbackIcon: b.category.icon,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  b.category.title(isAr),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(width: 6),
                              _StatusPill(
                                icon: b.stats.assessed == 0
                                    ? Icons.help_outline_rounded
                                    : b.isStrong
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.error_outline_rounded,
                                label: b.stats.assessed == 0
                                    ? s.p3StatusUnassessed
                                    : b.isStrong
                                        ? s.p3StatusCompleted
                                        : s.p3StatusAttention,
                                color: b.stats.assessed == 0
                                    ? p.sub
                                    : b.isStrong
                                        ? p.essential
                                        : p.optional,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            b.category.description(isAr),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.sub,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: b.score / 100.0,
                              minHeight: 5,
                              color: b.isStrong ? p.essential : p.gold,
                              backgroundColor: p.track,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 4. Top Recommended Security Actions
              if (score.recommendations.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  s.p3RecommendedTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                for (final rec in score.recommendations.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () =>
                          _openChecklist(initialCategory: rec.category.id),
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(Icons.tips_and_updates_outlined,
                                color: p.gold, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rec.item.title(isAr),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    rec.category.title(isAr),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.sub, fontSize: 11.2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.p3EstimatedGain(rec.estimatedScoreGain),
                              style: TextStyle(
                                color: p.essential,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],

              // 5. Incident Response Guides Quick Row
              const SizedBox(height: 16),
              Text(
                s.p3IncidentGuidesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final cat in CyberSosCatalog.all)
                    ActionChip(
                      avatar: Icon(cat.icon, size: 16, color: p.gold),
                      label: Text(cat.title(isAr)),
                      onPressed: () {
                        Navigator.of(context).push(
                          FadeSlideRoute<void>(
                            builder: (_) => IncidentWorkflowScreen(
                              category: cat,
                              protectionController: pc,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),

              // 6. Existing Active Protection & Learning Tools
              const SizedBox(height: 22),
              Text(
                s.protectionActiveToolsTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              _ProtectionToolTile(
                icon: Icons.mark_email_read_outlined,
                gradient: [p.goldDeep, p.gold],
                title: s.protectionMsgAnalysisTitle,
                subtitle: s.protectionMsgAnalysisSubtitle,
                trailingBadge: widget.basirahController?.isReady == true
                    ? s.basirahOnlineLabel
                    : s.basirahNotConfiguredLabel,
                badgeColor:
                    widget.basirahController?.isReady == true ? p.essential : p.sub,
                onTap: widget.onOpenBasirahTab,
              ),
              const SizedBox(height: 10),
              _ProtectionToolTile(
                icon: Icons.menu_book_rounded,
                gradient: [p.info, p.goldDeep],
                title: s.protectionGuidanceTitle,
                subtitle:
                    '${s.protectionGuidanceSubtitle} (${widget.controller.bundle.articles.length} · ${widget.controller.stories.length})',
                onTap: () => widget.onOpenLearningSubTab(3),
              ),
              const SizedBox(height: 10),
              _ProtectionToolTile(
                icon: Icons.fingerprint_rounded,
                gradient: p.brandGradient,
                title: s.cgSettingsTitle,
                subtitle: s.cgSettingsSubtitle,
                trailingBadge: bioOn
                    ? s.protectionBiometricActive
                    : s.protectionBiometricInactive,
                badgeColor: bioOn ? p.essential : p.sub,
                onTap: widget.onOpenProfileTab,
              ),

              // 7. Quick Library Shortcuts
              if (quickSections.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  s.protectionDeviceAccountsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  s.protectionDeviceAccountsSubtitle,
                  style: TextStyle(color: p.sub, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final ts = MediaQuery.textScalerOf(context)
                        .scale(1.0)
                        .clamp(1.0, 1.5);
                    final cols = constraints.maxWidth >= 720 ? 4 : 2;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: quickSections.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: (132 * ts).roundToDouble(),
                      ),
                      itemBuilder: (context, idx) {
                        final sec = quickSections[idx];
                        final st = widget.controller.sectionStats(sec);
                        final grad = p.sectionGradient(sec.slug);
                        return ScaleTap(
                          onTap: () => widget.onOpenSection(sec),
                          child: NexaryxCard(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    GradientMedallion(
                                      icon: sectionIconData(sec.icon),
                                      colors: grad,
                                      size: 36,
                                      iconSize: 18,
                                      radius: 11,
                                    ),
                                    Text(
                                      '${st.percent}%',
                                      style: TextStyle(
                                        color: grad.first,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  sec.copy(isAr).title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontSize: 13.2, height: 1.25),
                                ),
                                const SizedBox(height: 6),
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
                        );
                      },
                    );
                  },
                ),
              ],

              // 8. Honest Transparency Note (All scheduled Phase 3/4 core tools are now active)
              const SizedBox(height: 22),
              NexaryxCard(
                gradient: LinearGradient(colors: p.softGradient),
                borderColor: p.stroke,
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, color: p.gold, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.protectionHonestyNote,
                        style: TextStyle(
                          color: p.sub,
                          fontSize: 12.2,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.panel.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.stroke),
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
              style: TextStyle(
                color: color,
                fontSize: 10.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProtectionToolTile extends StatelessWidget {
  const _ProtectionToolTile({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
    this.imageAsset,
    this.trailingBadge,
    this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final String? imageAsset;
  final String? trailingBadge;
  final Color? badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isAr = Directionality.of(context) == TextDirection.rtl;
    return ScaleTap(
      onTap: onTap,
      child: NexaryxCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            if (imageAsset != null)
              CyberelleArtBadge(
                assetPath: imageAsset!,
                size: 48,
                radius: 14,
                fallbackIcon: icon,
                fallbackColors: gradient,
              )
            else
              GradientMedallion(
                icon: icon,
                colors: gradient,
                size: 44,
                iconSize: 21,
                radius: 14,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (trailingBadge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (badgeColor ?? p.sub).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            trailingBadge!,
                            style: TextStyle(
                              fontFamily: NexaryxTheme.labelFontOf(context),
                              color: badgeColor ?? p.sub,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
              color: p.sub,
            ),
          ],
        ),
      ),
    );
  }
}


