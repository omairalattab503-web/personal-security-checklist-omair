import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'platform_safety_repository.dart';
import 'threat_intel_models.dart';
import 'threat_radar_controller.dart';

/// 3-tab **Security Notification Center (مركز التنبيهات الأمنية)**:
/// - In-App Alerts Inbox (with honest distinction from remote push)
/// - Notification Controls
/// - Optional Local Personalization Preferences
class SecurityNotificationCenterScreen extends StatelessWidget {
  const SecurityNotificationCenterScreen({
    super.key,
    required this.appController,
    required this.radarController,
    this.onOpenAlert,
    this.initialTab = 0,
  });

  final AppController appController;
  final ThreatRadarController radarController;
  final ValueChanged<ThreatAlert>? onOpenAlert;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([appController, radarController]),
      builder: (context, _) {
        final s = appController.strings;
        final isAr = appController.isAr;

        return DefaultTabController(
          length: 3,
          initialIndex: initialTab.clamp(0, 2),
          child: Scaffold(
            appBar: AppBar(
              title: Text(s.p5NotificationCenterTitle),
              actions: [
                if (radarController.unreadNotificationCount > 0)
                  TextButton(
                    onPressed: radarController.markAllInboxRead,
                    child: Text(
                      s.p5MarkAllRead,
                      style: TextStyle(color: p.gold, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(text: s.p5InboxTab),
                  Tab(text: s.p5ControlsTab),
                  Tab(text: s.p5PersonalizeTab),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _InboxTab(
                  isAr: isAr,
                  appController: appController,
                  radarController: radarController,
                  onOpenAlert: onOpenAlert,
                ),
                _ControlsTab(
                  appController: appController,
                  radarController: radarController,
                ),
                _PersonalizeTab(
                  appController: appController,
                  radarController: radarController,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InboxTab extends StatelessWidget {
  const _InboxTab({
    required this.isAr,
    required this.appController,
    required this.radarController,
    this.onOpenAlert,
  });

  final bool isAr;
  final AppController appController;
  final ThreatRadarController radarController;
  final ValueChanged<ThreatAlert>? onOpenAlert;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final items = radarController.notificationInboxAlerts;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
      children: [
        NexaryxCard(
          padding: const EdgeInsets.all(12),
          borderColor: p.info.withValues(alpha: 0.4),
          child: Text(
            s.p5NotificationDistinction,
            style: TextStyle(color: p.sub, fontSize: 11.8, height: 1.45),
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          NexaryxEmptyState(
            icon: Icons.notifications_none_rounded,
            title: s.p5InboxEmptyTitle,
            imageAsset: CyberelleAssets.emptyNoRecentActivity,
          )
        else
          for (final a in items) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: NexaryxCard(
                padding: const EdgeInsets.all(13),
                borderColor: radarController.isRead(a.id) ? p.line : p.gold.withValues(alpha: 0.5),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onOpenAlert?.call(a),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            radarController.isRead(a.id)
                                ? Icons.notifications_outlined
                                : Icons.notifications_active_rounded,
                            color: radarController.isRead(a.id) ? p.sub : p.gold,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              a.title(isAr),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.summary(isAr),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12, height: 1.45),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            s.p5SeverityLabel(a.severity.id),
                            style: TextStyle(
                              color: a.isHighPriority ? p.advanced : p.info,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            a.sourceOrg,
                            style: TextStyle(color: p.sub, fontSize: 11),
                          ),
                          if (!radarController.isRead(a.id))
                            Text(
                              s.p5UnreadBadge,
                              style: TextStyle(color: p.gold, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
      ],
    );
  }
}

class _ControlsTab extends StatelessWidget {
  const _ControlsTab({
    required this.appController,
    required this.radarController,
  });

  final AppController appController;
  final ThreatRadarController radarController;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final np = radarController.notificationPrefs;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
      children: [
        NexaryxCard(
          padding: const EdgeInsets.all(6),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                SwitchListTile(
                  value: np.enabled,
                  onChanged: (v) => radarController.updateNotificationPrefs(
                    np.copyWith(enabled: v),
                  ),
                  title: Text(s.p5NotifEnableTitle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
                const Divider(),
                SwitchListTile(
                  value: np.importantOnly,
                  onChanged: np.enabled
                      ? (v) => radarController.updateNotificationPrefs(
                            np.copyWith(importantOnly: v),
                          )
                      : null,
                  title: Text(s.p5NotifImportantOnly, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
                const Divider(),
                SwitchListTile(
                  value: np.quietHoursEnabled,
                  onChanged: np.enabled
                      ? (v) => radarController.updateNotificationPrefs(
                            np.copyWith(quietHoursEnabled: v),
                          )
                      : null,
                  title: Text(s.p5NotifQuietHours, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(s.p5NotifCadenceLabel, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (c, label) in [
              (NotificationCadence.off, s.p5CadenceOff),
              (NotificationCadence.daily, s.p5CadenceDaily),
              (NotificationCadence.weekly, s.p5CadenceWeekly),
            ])
              ChoiceChip(
                label: Text(label),
                selected: np.cadence == c,
                onSelected: (_) => radarController.updateNotificationPrefs(
                  np.copyWith(cadence: c),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(s.p5ThreatCategories, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final cat in ThreatCategory.values)
              FilterChip(
                label: Text(s.p5CategoryLabel(cat.id), style: const TextStyle(fontSize: 11.5)),
                selected: np.enabledCategories.contains(cat.id),
                onSelected: (sel) {
                  final next = {...np.enabledCategories};
                  if (sel) {
                    next.add(cat.id);
                  } else {
                    next.remove(cat.id);
                  }
                  radarController.updateNotificationPrefs(np.copyWith(enabledCategories: next));
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        NexaryxCard(
          padding: const EdgeInsets.all(12),
          borderColor: p.line,
          child: Text(s.p5NotificationDistinction, style: TextStyle(color: p.sub, fontSize: 11.8, height: 1.45)),
        ),
      ],
    );
  }
}

class _PersonalizeTab extends StatelessWidget {
  const _PersonalizeTab({
    required this.appController,
    required this.radarController,
  });

  final AppController appController;
  final ThreatRadarController radarController;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final prefs = radarController.personalization;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
      children: [
        NexaryxCard(
          padding: const EdgeInsets.all(13),
          borderColor: p.stroke,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.p5PersonalizeTitle, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(s.p5PersonalizePrivacyNote, style: TextStyle(color: p.sub, fontSize: 12, height: 1.45)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(s.p5DeviceOsLabel, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (id, label) in [
              ('all', s.p5FilterAll),
              ('android', 'Android'),
              ('ios', 'iOS'),
              ('desktop', 'Desktop'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: prefs.deviceOs == id,
                onSelected: (_) => radarController.updatePersonalization(
                  prefs.copyWith(deviceOs: id),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(s.p5InterestsLabel, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in const ['financial', 'jobs', 'privacy', 'social'])
              FilterChip(
                label: Text(s.p5InterestLabel(id)),
                selected: prefs.interests.contains(id),
                onSelected: (sel) {
                  final next = {...prefs.interests};
                  if (sel) {
                    next.add(id);
                  } else {
                    next.remove(id);
                  }
                  radarController.updatePersonalization(prefs.copyWith(interests: next));
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(s.p5AffectedPlatforms, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final plat in PlatformSafetyRepository.platforms)
              FilterChip(
                label: Text(plat.name, style: const TextStyle(fontSize: 11.8)),
                selected: prefs.selectedPlatforms.contains(plat.id),
                onSelected: (sel) {
                  final next = {...prefs.selectedPlatforms};
                  if (sel) {
                    next.add(plat.id);
                  } else {
                    next.remove(plat.id);
                  }
                  radarController.updatePersonalization(prefs.copyWith(selectedPlatforms: next));
                },
              ),
          ],
        ),
        if (prefs.hasPreferences) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => radarController.updatePersonalization(
              const ThreatPersonalizationPrefs(),
            ),
            icon: const Icon(Icons.restart_alt_rounded, size: 17),
            label: Text(s.p5ResetPersonalization),
          ),
        ],
      ],
    );
  }
}
