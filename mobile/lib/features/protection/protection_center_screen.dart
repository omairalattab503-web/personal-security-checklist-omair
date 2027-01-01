import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/section_icons.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/radial_progress.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import '../basirah/basirah_controller.dart';

/// Unified **TAB 04 — الحماية (Protection Center)**.
///
/// Organizes all real protection capabilities already implemented in the app,
/// while marking future-phase tools honestly as `قريباً` (disabled) with zero
/// simulated scanning or fabricated alerts.
class ProtectionCenterScreen extends StatelessWidget {
  const ProtectionCenterScreen({
    super.key,
    required this.controller,
    this.basirahController,
    required this.onOpenSection,
    required this.onOpenLearningSubTab,
    required this.onOpenBasirahTab,
    required this.onOpenProfileTab,
  });

  final AppController controller;
  final BasirahController? basirahController;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final ValueChanged<int> onOpenLearningSubTab;
  final VoidCallback onOpenBasirahTab;
  final VoidCallback onOpenProfileTab;

  static const _quickProtectionSlugs = [
    'authentication',
    'mobile-devices',
    'social-media',
    'email',
  ];

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final overall = controller.overallStats;
    final rankIndex = controller.securityRankIndex;
    final bioOn = controller.biometricLockEnabled;

    final quickSections = [
      for (final slug in _quickProtectionSlugs)
        if (controller.bundle.sectionBySlug(slug) != null)
          controller.bundle.sectionBySlug(slug)!,
    ];

    void showComingSoon() {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.protectionComingSoonSnack)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.protectionTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // 1. Personal Digital Awareness Indicator Hero Card (real progress only)
          StaggeredEntrance(
            index: 0,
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
                            percent: overall.percent,
                            size: 80,
                            strokeWidth: 8,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.protectionIndicatorTitle,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  s.completedOfTotal(overall.done, overall.total),
                                  style: TextStyle(color: p.sub, fontSize: 13),
                                ),
                                const SizedBox(height: 8),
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
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.protectionSubtitle,
                        style: TextStyle(color: p.sub, fontSize: 12.8, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 2. Active Protection Tools
          Text(
            s.protectionActiveToolsTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),

          StaggeredEntrance(
            index: 1,
            child: _ProtectionToolTile(
              icon: Icons.checklist_rounded,
              gradient: p.heroGradient,
              title: s.protectionChecklistTitle,
              subtitle:
                  '${s.protectionChecklistSubtitle} (${overall.done}/${overall.total})',
              onTap: () => onOpenLearningSubTab(0),
            ),
          ),
          const SizedBox(height: 10),

          StaggeredEntrance(
            index: 2,
            child: _ProtectionToolTile(
              icon: Icons.mark_email_read_outlined,
              gradient: [p.goldDeep, p.gold],
              title: s.protectionMsgAnalysisTitle,
              subtitle: s.protectionMsgAnalysisSubtitle,
              trailingBadge: basirahController?.isReady == true
                  ? s.basirahOnlineLabel
                  : s.basirahNotConfiguredLabel,
              badgeColor: basirahController?.isReady == true ? p.essential : p.sub,
              onTap: onOpenBasirahTab,
            ),
          ),
          const SizedBox(height: 10),

          StaggeredEntrance(
            index: 3,
            child: _ProtectionToolTile(
              icon: Icons.menu_book_rounded,
              gradient: [p.info, p.goldDeep],
              title: s.protectionGuidanceTitle,
              subtitle:
                  '${s.protectionGuidanceSubtitle} (${controller.bundle.articles.length} · ${controller.stories.length})',
              onTap: () => onOpenLearningSubTab(3),
            ),
          ),
          const SizedBox(height: 10),

          StaggeredEntrance(
            index: 4,
            child: _ProtectionToolTile(
              icon: Icons.fingerprint_rounded,
              gradient: p.brandGradient,
              title: s.cgSettingsTitle,
              subtitle: s.cgSettingsSubtitle,
              trailingBadge: bioOn
                  ? s.protectionBiometricActive
                  : s.protectionBiometricInactive,
              badgeColor: bioOn ? p.essential : p.sub,
              onTap: onOpenProfileTab,
            ),
          ),

          // 3. Smartphone & Account Protection Shortcuts (real sections)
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
                final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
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
                    final st = controller.sectionStats(sec);
                    final grad = p.sectionGradient(sec.slug);
                    return ScaleTap(
                      onTap: () => onOpenSection(sec),
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                              sec.copy(controller.isAr).title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontSize: 13.2,
                                    height: 1.25,
                                  ),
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

          // 4. Future-Phase Scheduled Modules (strictly disabled / coming-soon)
          const SizedBox(height: 22),
          Text(
            s.protectionComingSoonTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _ComingSoonTile(
            icon: Icons.emergency_outlined,
            title: s.protectionSosTitle,
            subtitle: s.protectionSosSubtitle,
            badge: s.protectionComingSoonBadge,
            onTap: showComingSoon,
          ),
          const SizedBox(height: 10),
          _ComingSoonTile(
            icon: Icons.link_rounded,
            title: s.protectionLinkCheckTitle,
            subtitle: s.protectionLinkCheckSubtitle,
            badge: s.protectionComingSoonBadge,
            onTap: showComingSoon,
          ),

          // 5. Honest Transparency Note
          const SizedBox(height: 18),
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
                    style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
                fontSize: 11,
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
    this.trailingBadge,
    this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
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
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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

class _ComingSoonTile extends StatelessWidget {
  const _ComingSoonTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Opacity(
      opacity: 0.72,
      child: ScaleTap(
        onTap: onTap,
        child: NexaryxCard(
          padding: const EdgeInsets.all(14),
          borderColor: p.line,
          child: Row(
            children: [
              GradientMedallion(
                icon: icon,
                colors: [p.track, p.track],
                size: 42,
                iconSize: 20,
                radius: 13,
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
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: p.text,
                              ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.tint,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.stroke),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontFamily: NexaryxTheme.labelFontOf(context),
                              color: p.gold,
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
              Icon(Icons.lock_clock_outlined, color: p.sub, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
