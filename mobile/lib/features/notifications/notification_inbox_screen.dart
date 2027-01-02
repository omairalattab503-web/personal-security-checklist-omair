import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'notification_controller.dart';
import 'notification_models.dart';

class NotificationInboxScreen extends StatelessWidget {
  const NotificationInboxScreen({
    super.key,
    required this.appController,
    required this.notificationController,
    this.onOpenRoute,
  });

  final AppController appController;
  final NotificationController notificationController;
  final ValueChanged<ParsedNotificationRoute>? onOpenRoute;

  String _formatDate(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final isAr = appController.isAr;

    return ListenableBuilder(
      listenable: Listenable.merge([appController, notificationController]),
      builder: (context, _) {
        final nc = notificationController;
        final items = nc.inboxItems;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 10,
            title: Text(
              s.m8NotifInboxTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              if (nc.unreadCount > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: nc.markAllAsRead,
                    child: Text(
                      s.m8InboxMarkAllRead,
                      maxLines: 1,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: nc.refreshInbox,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                if (nc.inboxStatus == NotificationInboxStatus.offline &&
                    items.isNotEmpty) ...[
                  NexaryxCard(
                    borderColor: p.optional.withValues(alpha: 0.45),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.wifi_off_rounded, size: 18, color: p.optional),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.m8InboxOfflineBanner,
                            style: TextStyle(color: p.sub, fontSize: 12.2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (nc.inboxStatus == NotificationInboxStatus.error) ...[
                  NexaryxCard(
                    borderColor: p.advanced.withValues(alpha: 0.45),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, size: 18, color: p.advanced),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.m8InboxErrorBanner,
                            style: TextStyle(color: p.sub, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (nc.inboxStatus == NotificationInboxStatus.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: NexaryxEmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: s.m8InboxEmptyTitle,
                      subtitle: s.m8InboxEmptySub,
                    ),
                  )
                else
                  for (final item in items) ...[
                    _NotificationInboxTile(
                      item: item,
                      isAr: isAr,
                      unread: !nc.readIds.contains(item.id),
                      dateLabel: _formatDate(item.publishedAt),
                      onTap: () {
                        nc.markAsRead(item.id);
                        if (item.targetPostId != null && onOpenRoute != null) {
                          onOpenRoute!(item.parsedRoute);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationInboxTile extends StatelessWidget {
  const _NotificationInboxTile({
    required this.item,
    required this.isAr,
    required this.unread,
    required this.dateLabel,
    required this.onTap,
  });

  final PublicNotificationItem item;
  final bool isAr;
  final bool unread;
  final String dateLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final (icon, colors) = switch (item.type) {
      'security_alert' => (
          Icons.shield_rounded,
          [p.advanced, p.gold],
        ),
      'announcement' => (
          Icons.campaign_rounded,
          [p.info, p.accentSecondary],
        ),
      _ => (
          Icons.article_rounded,
          p.brandGradient,
        ),
    };

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: unread ? p.gold.withValues(alpha: 0.5) : p.line,
          width: unread ? 1.3 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GradientMedallion(
                icon: icon,
                colors: colors,
                size: 40,
                iconSize: 20,
                radius: 13,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title(isAr),
                            style: TextStyle(
                              fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 14,
                              color: p.text,
                            ),
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: p.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body(isAr),
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 12.6,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            dateLabel,
                            style: TextStyle(
                              color: p.sub,
                              fontSize: 11,
                              fontFamily: 'JetBrainsMono',
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (item.targetPostId != null)
                          Icon(
                            isAr
                                ? Icons.arrow_back_rounded
                                : Icons.arrow_forward_rounded,
                            size: 16,
                            color: p.gold,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
