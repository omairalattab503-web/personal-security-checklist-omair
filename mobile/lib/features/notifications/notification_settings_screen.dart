import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'notification_controller.dart';
import 'notification_inbox_screen.dart';
import 'notification_models.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({
    super.key,
    required this.appController,
    required this.notificationController,
    this.onOpenRoute,
  });

  final AppController appController;
  final NotificationController notificationController;
  final ValueChanged<ParsedNotificationRoute>? onOpenRoute;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final isAr = appController.isAr;

    return ListenableBuilder(
      listenable: Listenable.merge([appController, notificationController]),
      builder: (context, _) {
        final nc = notificationController;
        final prefs = nc.preferences;
        final status = nc.permissionStatus;
        final topics = nc.activeTopics.toList()..sort();

        final (statusLabel, statusColor, statusIcon) = switch (status) {
          NotificationPermissionStatus.authorized ||
          NotificationPermissionStatus.provisional =>
            (s.m8StatusAuthorized, p.essential, Icons.notifications_active_rounded),
          NotificationPermissionStatus.denied =>
            (s.m8StatusDenied, p.advanced, Icons.notifications_off_rounded),
          NotificationPermissionStatus.unavailable =>
            (s.m8StatusUnavailable, p.optional, Icons.cloud_off_rounded),
          NotificationPermissionStatus.notDetermined =>
            (s.m8StatusNotDetermined, p.info, Icons.notifications_none_rounded),
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(s.m8NotifSettingsTitle),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // Respectful contextual opt-in hero card
              NexaryxCard(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: p.softGradient,
                ),
                borderColor: p.stroke,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GradientMedallion(
                          icon: statusIcon,
                          colors: status.isGranted
                              ? p.brandGradient
                              : [statusColor, p.accentSecondary],
                          size: 46,
                          iconSize: 23,
                          radius: 15,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.m8OptInHeroTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: statusColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.m8OptInHeroBody,
                      style: TextStyle(color: p.sub, fontSize: 13, height: 1.5),
                    ),
                    if (!status.isGranted && nc.isPushAvailable) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              nc.requestEnableWithContext(isAr: isAr),
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: Text(s.m8EnableBtn),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (status == NotificationPermissionStatus.denied ||
                  status == NotificationPermissionStatus.unavailable) ...[
                const SizedBox(height: 12),
                NexaryxCard(
                  borderColor: statusColor.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        status == NotificationPermissionStatus.denied
                            ? Icons.info_outline_rounded
                            : Icons.wifi_off_rounded,
                        color: statusColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.m8DeniedHint,
                          style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Master toggle
              Card(
                child: SwitchListTile(
                  secondary: GradientMedallion(
                    icon: Icons.tune_rounded,
                    colors: p.brandGradient,
                    size: 38,
                    iconSize: 20,
                    radius: 12,
                  ),
                  title: Text(
                    s.m8MasterSwitchTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.m8MasterSwitchSubtitle,
                    style: TextStyle(color: p.sub, fontSize: 12),
                  ),
                  value: prefs.pushEnabled && status.isGranted,
                  onChanged: nc.isPushAvailable
                      ? (v) => nc.setPushEnabled(v, isAr: isAr)
                      : null,
                ),
              ),

              const SizedBox(height: 12),

              // Category toggles
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(Icons.article_outlined, color: p.gold),
                      title: Text(
                        s.m8CatNewPosts,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        s.m8CatNewPostsSub,
                        style: TextStyle(color: p.sub, fontSize: 12),
                      ),
                      value: prefs.newPostsEnabled,
                      onChanged: (prefs.pushEnabled && status.isGranted)
                          ? (v) => nc.setCategoryEnabled(
                                NotificationCategoryPref.newPosts,
                                v,
                                isAr: isAr,
                              )
                          : null,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: Icon(Icons.shield_outlined, color: p.advanced),
                      title: Text(
                        s.m8CatSecurityAlerts,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        s.m8CatSecurityAlertsSub,
                        style: TextStyle(color: p.sub, fontSize: 12),
                      ),
                      value: prefs.securityAlertsEnabled,
                      onChanged: (prefs.pushEnabled && status.isGranted)
                          ? (v) => nc.setCategoryEnabled(
                                NotificationCategoryPref.securityAlerts,
                                v,
                                isAr: isAr,
                              )
                          : null,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: Icon(Icons.campaign_outlined, color: p.info),
                      title: Text(
                        s.m8CatAnnouncements,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        s.m8CatAnnouncementsSub,
                        style: TextStyle(color: p.sub, fontSize: 12),
                      ),
                      value: prefs.announcementsEnabled,
                      onChanged: (prefs.pushEnabled && status.isGranted)
                          ? (v) => nc.setCategoryEnabled(
                                NotificationCategoryPref.announcements,
                                v,
                                isAr: isAr,
                              )
                          : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Active language-aware topic pills
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.language_rounded, size: 18, color: p.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.m8TopicsHeading,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (topics.isEmpty)
                      Text(
                        s.m8TopicsEmpty,
                        style: TextStyle(color: p.sub, fontSize: 12.5),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final topic in topics)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: p.gold.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: p.gold.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  topic,
                                  style: TextStyle(
                                    fontFamily: 'JetBrainsMono',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.gold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Shortcut to Public Notification Inbox
              Card(
                child: ListTile(
                  leading: GradientMedallion(
                    icon: Icons.inbox_rounded,
                    colors: [p.gold, p.accentSecondary],
                    size: 38,
                    iconSize: 20,
                    radius: 12,
                  ),
                  title: Text(
                    s.m8NotifOpenInbox,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    nc.unreadCount > 0
                        ? s.m8InboxUnreadCount(nc.unreadCount)
                        : s.m8NotifInboxTitle,
                    style: TextStyle(color: p.sub, fontSize: 12),
                  ),
                  trailing: Icon(
                    isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationInboxScreen(
                          appController: appController,
                          notificationController: nc,
                          onOpenRoute: onOpenRoute,
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 16, color: p.sub),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.m8PrivacyFootnote,
                        style: TextStyle(color: p.sub, fontSize: 12, height: 1.45),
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
