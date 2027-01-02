import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/presentation/avatar_catalog.dart';
import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/adaptive_artwork_card.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../core/widgets/priority_badge.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../data/models/story_models.dart';
import '../../data/models/user_state.dart';
import '../../state/app_controller.dart';
import '../basirah/basirah_activation_card.dart';
import '../basirah/basirah_controller.dart';
import '../gamification/gamification_controller.dart';
import '../protection/protection_controller.dart';
import '../protection/protection_models.dart';
import '../publishing/dynamic_posts_controller.dart';
import '../publishing/publishing_models.dart';
import '../publishing/widgets/home_latest_posts_section.dart';
import '../settings/theme_studio.dart';
import '../threat_intel/threat_radar_controller.dart';
import 'digital_security_pulse_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    this.basirahController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.onOpenThreatRadar,
    this.onOpenBasirahChat,
    this.onOpenBasirahSettings,
    this.onOpenBasirahTab,
    this.onOpenProtectionTab,
    this.onOpenCyberSos,
    this.onOpenSecurityScore,
    this.onOpenSafetyChecklist,
    this.onOpenDailyChallenge,
    this.onOpenAchievementsXp,
    this.onOpenLearningJourney,
    required this.onOpenChecklistsTab,
    this.onOpenStoriesTab,
    required this.onOpenSection,
    this.onOpenLesson,
    this.onOpenArticle,
    this.onOpenStory,
    this.dynamicPostsController,
    this.onOpenPublishedPost,
    this.onOpenPostsFeed,
    this.onOpenProfileTab,
    this.onCelebrate,
  });

  final AppController controller;
  final BasirahController? basirahController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final VoidCallback? onOpenThreatRadar;
  final VoidCallback? onOpenBasirahChat;
  final VoidCallback? onOpenBasirahSettings;
  final VoidCallback? onOpenBasirahTab;
  final VoidCallback? onOpenProtectionTab;
  final VoidCallback? onOpenCyberSos;
  final VoidCallback? onOpenSecurityScore;
  final void Function({ProtectionCategoryId? initialCategory})?
      onOpenSafetyChecklist;
  final VoidCallback? onOpenDailyChallenge;
  final VoidCallback? onOpenAchievementsXp;
  final VoidCallback? onOpenLearningJourney;
  final VoidCallback onOpenChecklistsTab;
  final VoidCallback? onOpenStoriesTab;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final void Function(GuideArticle article)? onOpenArticle;
  final void Function(CyberStory story)? onOpenStory;
  final DynamicPostsController? dynamicPostsController;
  final void Function(PublishedPost post)? onOpenPublishedPost;
  final VoidCallback? onOpenPostsFeed;
  final VoidCallback? onOpenProfileTab;
  final VoidCallback? onCelebrate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static final _mdLinkRegex = RegExp(r'\[([^\]]+)\]\([^)]+\)');
  bool _showBreakdown = false;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final c = widget.controller;
    final s = c.strings;
    final overall = c.overallStats;
    final nextStep = c.nextRecommendedStep;
    final dailyTip = c.dailyTip;
    final recent = c.recentLessons;
    final rankIndex = c.securityRankIndex;

    final rankIcon = switch (rankIndex) {
      4 => Icons.workspace_premium_rounded,
      3 => Icons.verified_user_rounded,
      2 => Icons.shield_rounded,
      1 => Icons.explore_rounded,
      _ => Icons.auto_awesome_rounded,
    };

    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: NexaryxLogo(size: 26),
        ),
        actions: [
          IconButton(
            tooltip: s.themeStudioTitle,
            onPressed: () => showThemeStudioSheet(context, c),
            icon: Icon(Icons.palette_outlined, color: p.gold),
          ),
          TextButton(
            onPressed: c.toggleLanguage,
            child: Text(
              c.isAr ? 'EN' : 'عربي',
              style: TextStyle(
                fontFamily: c.isAr
                    ? NexaryxTheme.englishFont
                    : NexaryxTheme.defaultLabelFont,
                fontFamilyFallback: NexaryxTheme.fontFallback,
                color: p.text,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          IconButton(
            tooltip: s.theme,
            onPressed: c.toggleQuickTheme,
            icon: Icon(
              p.brightness == Brightness.dark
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
          final crossAxisCount = constraints.maxWidth >= 900 ? 3 : 2;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
            children: [
              // Welcome & Avatar Strip
              StaggeredEntrance(
                index: 0,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: s.welcomeGreeting(c.displayName),
                              children: [
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(start: 6),
                                    child: Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 18,
                                      color: p.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              fontFamily: NexaryxTheme.displayFontOf(context),
                              fontFamilyFallback: NexaryxTheme.fontFallback,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: p.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.splashTagline,
                            style: TextStyle(color: p.sub, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ScaleTap(
                      onTap: widget.onOpenProfileTab,
                      child: CyberelleAvatarBadge(
                        avatarPresetId: c.avatarPresetId,
                        radius: 22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Learning Progress Hero Card (enhanced with theme-adaptive artwork cap — no duplicate banner)
              StaggeredEntrance(
                index: 1,
                child: NexaryxCard(
                  padding: EdgeInsets.zero,
                  borderColor: p.stroke,
                  child: Column(
                    children: [
                      Builder(
                        builder: (context) {
                          final homeArt = VisualPresentationResolver.resolve(
                            themeId: c.themeId,
                            placement: ArtworkPlacement.homeBanner,
                          );
                          if (homeArt.family == ArtworkFamily.youth) {
                            return YouthWideHeroBanner(
                              artwork: homeArt,
                              eyebrow: s.adaptiveHomeEyebrow,
                              title: s.adaptiveHomeYouthTitle,
                              subtitle: s.adaptiveHomeYouthSubtitle,
                              height: 146,
                              borderRadius: 21,
                              compactBottomCorners: true,
                            );
                          }
                          if (homeArt.family == ArtworkFamily.feminine) {
                            return ExcludeSemantics(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(21),
                                ),
                                child: SizedBox(
                                  height: 92,
                                  width: double.infinity,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        homeArt.assetPath,
                                        fit: BoxFit.cover,
                                        alignment: homeArt.alignment,
                                        cacheWidth: homeArt.cacheWidth,
                                        errorBuilder: (_, __, ___) =>
                                            const SizedBox.shrink(),
                                      ),
                                      const DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.transparent,
                                              Color(0x5507070D),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      AuroraBackdrop(
                        borderRadius: 22,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  RadialProgress(percent: overall.percent, size: 86, strokeWidth: 8),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(999),
                                            color: p.panel.withValues(alpha: 0.85),
                                            border: Border.all(color: p.stroke),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(rankIcon, size: 14, color: p.gold),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  s.securityRankLabel(rankIndex),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: p.gold,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          s.overallProgress,
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          s.completedOfTotal(overall.done, overall.total),
                                          style: TextStyle(color: p.sub, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: s.progressDetails,
                                    onPressed: () => setState(() => _showBreakdown = !_showBreakdown),
                                    icon: AnimatedRotation(
                                      turns: _showBreakdown ? 0.5 : 0,
                                      duration: const Duration(milliseconds: 220),
                                      child: Icon(Icons.keyboard_arrow_down_rounded, color: p.gold, size: 26),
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
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: _showBreakdown
                            ? Column(
                                children: [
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
                                        for (final section in c.bundle.sections)
                                          _SectionMiniRow(
                                            section: section,
                                            isAr: c.isAr,
                                            stats: c.sectionStats(section),
                                            colors: p.sectionGradient(section.slug),
                                            onTap: () => widget.onOpenSection(section),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Digital Security Pulse Card (live metrics)
              StaggeredEntrance(
                index: 2,
                child: DigitalSecurityPulseCard(
                  controller: c,
                  onOpenLesson: widget.onOpenLesson,
                  onOpenSection: widget.onOpenSection,
                ),
              ),
              const SizedBox(height: 16),

              // Compact Phase 2 XP, Level, Daily Challenge & Latest Badge Card
              if (widget.gamificationController != null) ...[
                ListenableBuilder(
                  listenable: widget.gamificationController!,
                  builder: (context, _) {
                    final gc = widget.gamificationController!;
                    final lvl = gc.userLevel;
                    final latestBadge = gc.latestUnlockedAchievement;
                    final challengeDone = gc.isTodayChallengeCompleted;
                    final resume = gc.learningProgress.continueLesson;
                    return StaggeredEntrance(
                      index: 2,
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(15),
                        borderColor: p.stroke,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: widget.onOpenAchievementsXp,
                              child: Row(
                                children: [
                                  GradientMedallion(
                                    icon: lvl.current.icon,
                                    colors: p.heroGradient,
                                    size: 42,
                                    iconSize: 21,
                                    radius: 13,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${s.levelLabel(lvl.current.level)} · ${lvl.current.title(c.isAr)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          lvl.next != null
                                              ? '${lvl.totalXp} XP · ${s.xpToNextLevel(lvl.xpRemaining, lvl.next!.level)}'
                                              : '${lvl.totalXp} XP · ${s.maxLevelReached}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: p.sub, fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (latestBadge != null) ...[
                                    const SizedBox(width: 6),
                                    Tooltip(
                                      message: latestBadge.title(c.isAr),
                                      child: Icon(latestBadge.icon, color: p.gold, size: 20),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: lvl.progress,
                                minHeight: 6,
                                color: p.gold,
                                backgroundColor: p.track,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (widget.onOpenDailyChallenge != null)
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: widget.onOpenDailyChallenge,
                                    icon: Icon(
                                      challengeDone
                                          ? Icons.check_circle_rounded
                                          : Icons.bolt_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      challengeDone
                                          ? s.dailyChallengeCompletedBadge
                                          : s.dailyChallengeTitle,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                if (resume != null && widget.onOpenLesson != null)
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () {
                                      gc.setLastLesson(resume.item.id);
                                      widget.onOpenLesson!(resume.section, resume.item);
                                    },
                                    icon: const Icon(Icons.play_arrow_rounded, size: 17),
                                    label: Text(
                                      s.continueFromLastLesson,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],

              // BASIRAH AI Activation / Setup Card
              if (widget.basirahController != null &&
                  (widget.onOpenBasirahTab != null || widget.onOpenBasirahChat != null) &&
                  widget.onOpenBasirahSettings != null) ...[
                StaggeredEntrance(
                  index: 2,
                  child: BasirahActivationCard(
                    basirahController: widget.basirahController!,
                    onOpenChat: widget.onOpenBasirahTab ?? widget.onOpenBasirahChat!,
                    onOpenSettings: widget.onOpenBasirahSettings!,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Phase 3 Protection Score, Checklist & Cyber SOS Compact Card
              if (widget.onOpenProtectionTab != null) ...[
                StaggeredEntrance(
                  index: 3,
                  child: widget.protectionController != null
                      ? ListenableBuilder(
                          listenable: widget.protectionController!,
                          builder: (context, _) {
                            final pc = widget.protectionController!;
                            final score = pc.securityScore;
                            final stats = score.overallStats;
                            final topRec = score.recommendations.isEmpty
                                ? null
                                : score.recommendations.first;
                            return NexaryxCard(
                              padding: const EdgeInsets.all(15),
                              borderColor: p.stroke,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: widget.onOpenSecurityScore ??
                                        widget.onOpenProtectionTab,
                                    child: Row(
                                      children: [
                                        RadialProgress(
                                          percent: score.overall,
                                          size: 56,
                                          strokeWidth: 6,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                s.p3HomeProtectionTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${s.p3ScoreTitle}: ${score.overall}/100 · ${stats.completed}/${stats.applicable}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: p.gold,
                                                  fontSize: 11.8,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              if (topRec != null) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  topRec.item.title(c.isAr),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: p.sub,
                                                    fontSize: 11.3,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (widget.onOpenCyberSos != null)
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                              vertical: 7,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          onPressed: widget.onOpenCyberSos,
                                          icon: const Icon(
                                            Icons.emergency_outlined,
                                            size: 16,
                                          ),
                                          label: Text(
                                            s.p3OpenSosBtn,
                                            style: const TextStyle(fontSize: 11.8),
                                          ),
                                        ),
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 7,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: widget.onOpenProtectionTab,
                                        icon: const Icon(
                                          Icons.verified_user_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          s.p3OpenCenterBtn,
                                          style: const TextStyle(fontSize: 11.8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        )
                      : ScaleTap(
                          onTap: widget.onOpenProtectionTab,
                          child: NexaryxCard(
                            padding: const EdgeInsets.all(14),
                            borderColor: p.stroke,
                            child: Row(
                              children: [
                                GradientMedallion(
                                  icon: Icons.verified_user_rounded,
                                  colors: p.heroGradient,
                                  size: 44,
                                  iconSize: 21,
                                  radius: 14,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.protectionTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontSize: 15),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s.protectionHomeShortcutSubtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.sub,
                                          fontSize: 12,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  c.isAr
                                      ? Icons.chevron_left_rounded
                                      : Icons.chevron_right_rounded,
                                  color: p.gold,
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ],

              // Compact Phase 5 Threat Radar entry card
              if (widget.onOpenThreatRadar != null) ...[
                StaggeredEntrance(
                  index: 3,
                  child: ScaleTap(
                    onTap: widget.onOpenThreatRadar,
                    child: NexaryxCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: p.stroke,
                      child: Row(
                        children: [
                          GradientMedallion(
                            icon: Icons.radar_rounded,
                            colors: p.brandGradient,
                            size: 42,
                            iconSize: 21,
                            radius: 13,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.p5HomeRadarTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.threatRadarController?.featuredAlert?.title(c.isAr) ??
                                      s.p5RadarSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: p.sub, fontSize: 11.8),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (widget.threatRadarController != null &&
                              widget.threatRadarController!.unreadNotificationCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: p.gold.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${widget.threatRadarController!.unreadNotificationCount}',
                                style: TextStyle(
                                  color: p.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          else
                            Icon(
                              c.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                              color: p.gold,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Continue Learning Shortcut when no recent lesson yet
              if (recent.isEmpty) ...[
                StaggeredEntrance(
                  index: 3,
                  child: ScaleTap(
                    onTap: widget.onOpenChecklistsTab,
                    child: NexaryxCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: p.line,
                      child: Row(
                        children: [
                          GradientMedallion(
                            icon: Icons.menu_book_rounded,
                            colors: [p.info, p.goldDeep],
                            size: 42,
                            iconSize: 20,
                            radius: 13,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.continueLearningTitle,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.continueLearningSubtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                                ),
                              ],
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
                const SizedBox(height: 16),
              ],

              // Daily Cybersecurity Awareness Tip
              StaggeredEntrance(
                index: 2,
                child: ScaleTap(
                  onTap: () {
                    if (widget.onOpenLesson != null) {
                      widget.onOpenLesson!(dailyTip.section, dailyTip.item);
                    } else {
                      widget.onOpenSection(dailyTip.section, highlightItemId: dailyTip.item.id);
                    }
                  },
                  child: NexaryxCard(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: p.softGradient,
                    ),
                    borderColor: p.stroke,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GradientMedallion(
                          icon: Icons.lightbulb_outline_rounded,
                          colors: [p.warmYellow, p.orange],
                          size: 42,
                          iconSize: 21,
                          radius: 13,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.dailyTipTitle,
                                style: TextStyle(
                                  fontFamily: NexaryxTheme.labelFontOf(context),
                                  color: p.deepPurple,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dailyTip.item.copy(c.isAr).point,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dailyTip.item.copy(c.isAr).details.replaceAll(_mdLinkRegex, r'$1'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Real-World Cybersecurity Stories Spotlight (with featured story shortcut)
              if ((widget.onOpenStoriesTab != null || widget.onOpenStory != null) &&
                  c.stories.isNotEmpty) ...[
                StaggeredEntrance(
                  index: 3,
                  child: ScaleTap(
                    onTap: widget.onOpenStory != null
                        ? () => widget.onOpenStory!(c.stories.first)
                        : widget.onOpenStoriesTab,
                    child: NexaryxCard(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: p.brandGradient,
                      ),
                      borderColor: Colors.transparent,
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.auto_stories_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.featuredStoryTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  c.stories.first.title(c.isAr),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: NexaryxTheme.displayFontOf(context),
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            c.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Daily Learning Challenge Card
              StaggeredEntrance(
                index: 3,
                child: nextStep != null
                    ? NexaryxCard(
                        borderColor: p.stroke,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                GradientMedallion(
                                  icon: Icons.bolt_rounded,
                                  colors: [p.gold, p.goldDeep],
                                  size: 30,
                                  iconSize: 17,
                                  radius: 10,
                                ),
                                const SizedBox(width: 8),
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
                            const SizedBox(height: 10),
                            Text(
                              nextStep.item.copy(c.isAr).point,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              nextStep.section.copy(c.isAr).title,
                              style: TextStyle(color: p.sub, fontSize: 12.5),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                NexaryxGradientButton(
                                  label: s.markDone,
                                  icon: Icons.check_rounded,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    c.toggleCompleted(nextStep.item.id);
                                    widget.onCelebrate?.call();
                                  },
                                ),
                                NexaryxSecondaryButton(
                                  label: s.readLesson,
                                  onPressed: () {
                                    if (widget.onOpenLesson != null) {
                                      widget.onOpenLesson!(nextStep.section, nextStep.item);
                                    } else {
                                      widget.onOpenSection(
                                        nextStep.section,
                                        highlightItemId: nextStep.item.id,
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : NexaryxCard(
                        gradient: LinearGradient(colors: p.softGradient),
                        child: Row(
                          children: [
                            const CyberelleEmptyArt(
                              assetPath: CyberelleAssets.emptyChecklistComplete,
                              fallbackIcon: Icons.verified_rounded,
                              size: 56,
                            ),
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

              // Recently viewed horizontal strip
              if (recent.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(s.recentlyViewedTitle, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                SizedBox(
                  height: (110 * ts).roundToDouble(),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: recent.length.clamp(0, 6),
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final hit = recent[index];
                      final grad = p.sectionGradient(hit.section.slug);
                      return SizedBox(
                        width: 215,
                        child: ScaleTap(
                          onTap: () => widget.onOpenLesson?.call(hit.section, hit.item),
                          child: NexaryxCard(
                            padding: const EdgeInsets.all(13),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(sectionIconData(hit.section.icon), size: 15, color: grad.first),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        hit.section.copy(c.isAr).title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: grad.first, fontSize: 11.5, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  hit.item.copy(c.isAr).point,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.35),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // Dynamic Published Updates (Phase 04 M7 — renders empty when unconfigured/empty)
              if (widget.dynamicPostsController != null &&
                  widget.onOpenPublishedPost != null &&
                  widget.onOpenPostsFeed != null) ...[
                const SizedBox(height: 20),
                HomeLatestPostsSection(
                  controller: widget.dynamicPostsController!,
                  isAr: c.isAr,
                  strings: s,
                  onOpenPost: widget.onOpenPublishedPost!,
                  onOpenFeed: widget.onOpenPostsFeed!,
                ),
              ],

              // Featured Guides horizontal strip
              if (widget.onOpenArticle != null && c.bundle.articles.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(s.featuredGuidesTitle, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                SizedBox(
                  height: (124 * ts).roundToDouble(),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: c.bundle.articles.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final article = c.bundle.articles[index];
                      final copy = article.copy(c.isAr);
                      final grad = p.sectionGradient(c.bundle.sections[index % c.bundle.sections.length].slug);
                      return SizedBox(
                        width: 230,
                        child: ScaleTap(
                          onTap: () => widget.onOpenArticle!(article),
                          child: NexaryxCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    GradientMedallion(
                                      icon: Icons.menu_book_rounded,
                                      colors: grad,
                                      size: 28,
                                      iconSize: 15,
                                      radius: 8,
                                    ),
                                    const Spacer(),
                                    Text(
                                      s.readingTimeMin(AppController.estimateReadingMinutes(copy.body)),
                                      style: TextStyle(color: p.sub, fontSize: 11),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  copy.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Categories Heading
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            s.sectionsHeading,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.tint,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.stroke),
                          ),
                          child: Text(
                            '${c.bundle.sections.length}',
                            style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onOpenChecklistsTab,
                    child: Text(
                      s.fullChecklist,
                      maxLines: 1,
                      style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Vibrant 12-Category Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: c.bundle.sections.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: (176 * ts).roundToDouble(),
                ),
                itemBuilder: (context, index) {
                  final section = c.bundle.sections[index];
                  final copy = section.copy(c.isAr);
                  final st = c.sectionStats(section);
                  final grad = p.sectionGradient(section.slug);
                  return StaggeredEntrance(
                    index: 2 + (index % 6),
                    child: ScaleTap(
                      onTap: () => widget.onOpenSection(section),
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                GradientMedallion(
                                  icon: sectionIconData(section.icon),
                                  colors: grad,
                                  size: 40,
                                  iconSize: 19,
                                  radius: 12,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: grad.first.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${st.percent}%',
                                    style: TextStyle(
                                      color: grad.first,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 11),
                            Text(
                              copy.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 14.5),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              copy.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.sub, fontSize: 11.8, height: 1.38),
                            ),
                            const Spacer(),
                            Text(
                              s.doneCountShort(st.done, st.total),
                              style: TextStyle(color: p.sub, fontSize: 11.5),
                            ),
                            const SizedBox(height: 5),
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
  final ProgressStats stats;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final done = stats.done;
    final total = stats.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.text),
        ),
        const SizedBox(height: 1),
        Directionality(
          textDirection: TextDirection.ltr,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$done/$total',
              style: TextStyle(
                fontSize: 11.5,
                color: p.sub,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (_, val, __) => LinearProgressIndicator(
              value: val,
              minHeight: 5.5,
              color: color,
              backgroundColor: p.track,
            ),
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
    required this.colors,
    required this.onTap,
  });

  final SecuritySection section;
  final bool isAr;
  final ProgressStats stats;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final done = stats.done;
    final total = stats.total;
    final percent = stats.percent;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: colors.first, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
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
                  color: colors.first,
                  backgroundColor: p.track,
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
