import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import '../basirah/basirah_analysis_models.dart' show AnalysisType;
import 'platform_safety_screen.dart';
import 'scam_watch_screen.dart';
import 'security_notification_center_screen.dart';
import 'threat_detail_screen.dart';
import 'threat_intel_models.dart';
import 'threat_radar_controller.dart';
import 'threat_radar_painter.dart';
import 'threat_source_registry.dart';

/// Main **Phase 5 — Cyber Threat Radar (رادار التهديدات الرقمية)** hub.
///
/// Integrated inside the Protection tab (no 6th navigation tab).
class ThreatRadarScreen extends StatefulWidget {
  const ThreatRadarScreen({
    super.key,
    required this.appController,
    required this.radarController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
    this.onOpenSafetyChecklist,
    this.onAskBasirah,
  });

  final AppController appController;
  final ThreatRadarController radarController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;
  final VoidCallback? onOpenSafetyChecklist;
  final void Function(String promptContext, AnalysisType? analyzerMode)? onAskBasirah;

  @override
  State<ThreatRadarScreen> createState() => _ThreatRadarScreenState();
}

class _ThreatRadarScreenState extends State<ThreatRadarScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.radarController.searchQuery;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openAlertDetail(ThreatAlert alert) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => ThreatDetailScreen(
          alert: alert,
          appController: widget.appController,
          radarController: widget.radarController,
          onOpenSectionSlug: widget.onOpenSectionSlug,
          onOpenCyberSosId: widget.onOpenCyberSosId,
          onOpenSafetyChecklist: widget.onOpenSafetyChecklist,
          onAskBasirah: widget.onAskBasirah,
        ),
      ),
    );
  }

  void _openNotificationCenter({int initialTab = 0}) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => SecurityNotificationCenterScreen(
          appController: widget.appController,
          radarController: widget.radarController,
          onOpenAlert: _openAlertDetail,
          initialTab: initialTab,
        ),
      ),
    );
  }

  void _showSourcesSheet() {
    final p = NexaryxPalette.of(context);
    final s = widget.appController.strings;
    final isAr = widget.appController.isAr;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.p5SourcesTitle, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(s.p5SourcesSubtitle, style: TextStyle(color: p.sub, fontSize: 12)),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: ThreatSourceRegistry.sources.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final src = ThreatSourceRegistry.sources[idx];
                  return NexaryxCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(src.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.2)),
                            ),
                            Text(src.host, style: TextStyle(color: p.gold, fontSize: 10.8, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(src.usageNote(isAr), style: TextStyle(color: p.sub, fontSize: 11.8, height: 1.4)),
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => LinkLauncher.openExternal(src.officialUrl),
                            icon: const Icon(Icons.open_in_new_rounded, size: 15),
                            label: Text(s.p5OpenSource, style: const TextStyle(fontSize: 11.8)),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final rc = widget.radarController;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appController, rc]),
      builder: (context, _) {
        final s = widget.appController.strings;
        final isAr = widget.appController.isAr;
        final featured = rc.featuredAlert;
        final filtered = rc.filteredAlerts(isAr: isAr);
        final unreadCount = rc.unreadNotificationCount;

        final statusInfo = switch (rc.syncStatus) {
          ThreatSyncStatus.refreshing => (s.p5SyncRefreshing, p.info, Icons.sync_rounded),
          ThreatSyncStatus.upToDate => (s.p5SyncUpToDate, p.essential, Icons.check_circle_outline_rounded),
          ThreatSyncStatus.offline => (s.p5SyncOffline, p.optional, Icons.wifi_off_rounded),
          ThreatSyncStatus.partialFailure => (s.p5SyncPartial, p.optional, Icons.warning_amber_rounded),
          ThreatSyncStatus.invalidContent => (s.p5SyncInvalid, p.advanced, Icons.gpp_maybe_outlined),
          ThreatSyncStatus.error => (s.p5SyncError, p.advanced, Icons.cloud_off_rounded),
          _ => null,
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(s.p5RadarTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: s.p5NotificationCenterTitle,
                onPressed: _openNotificationCenter,
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount'),
                  child: Icon(Icons.notifications_outlined, color: p.gold),
                ),
              ),
              IconButton(
                tooltip: s.p5SourcesTitle,
                onPressed: _showSourcesSheet,
                icon: Icon(Icons.verified_outlined, color: p.sub),
              ),
              IconButton(
                tooltip: s.p5Refresh,
                onPressed: rc.syncStatus == ThreatSyncStatus.refreshing ? null : rc.refresh,
                icon: rc.syncStatus == ThreatSyncStatus.refreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.refresh_rounded, color: p.sub),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: rc.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              children: [
                if (rc.syncStatus == ThreatSyncStatus.loading && rc.allAlerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  // Status / Offline / Stale Banner
                  if (statusInfo != null || rc.isCacheStale || rc.lastSyncedAt != null) ...[
                    NexaryxCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      borderColor: (statusInfo?.$2 ?? p.line).withValues(alpha: 0.45),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (statusInfo != null)
                            Row(
                              children: [
                                Icon(statusInfo.$3, size: 17, color: statusInfo.$2),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    statusInfo.$1,
                                    style: TextStyle(
                                      color: statusInfo.$2,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (rc.syncStatus == ThreatSyncStatus.error ||
                                    rc.syncStatus == ThreatSyncStatus.offline ||
                                    rc.syncStatus == ThreatSyncStatus.invalidContent)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: rc.refresh,
                                    child: Text(s.p5Retry, style: const TextStyle(fontSize: 11.5)),
                                  ),
                              ],
                            ),
                          if (rc.isCacheStale) ...[
                            if (statusInfo != null) const SizedBox(height: 4),
                            Text(
                              s.p5CacheStaleBanner,
                              style: TextStyle(color: p.optional, fontSize: 11.4),
                            ),
                          ],
                          if (rc.lastSyncedAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              s.p5LastSyncedLabel(rc.lastSyncedAt!.toIso8601String().split('T').first),
                              style: TextStyle(color: p.sub, fontSize: 11),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Radar Visualization driven purely by actual published alerts
                  NexaryxCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: p.stroke,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ThreatRadarVisualization(
                          categoryCounts: rc.categoryCounts,
                          maxSeverityFor: rc.maxSeverityForCategory,
                          selectedCategory: rc.categoryFilter,
                          onSelectCategory: rc.setCategoryFilter,
                          caption: s.p5RadarDisclaimer,
                          labelForCategory: (c) => s.p5CategoryLabel(c.id),
                          labelForSeverity: (sev) => s.p5SeverityLabel(sev.id),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Quick Navigation: Scam Watch, Platform Safety, Notifications, Personalize
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _QuickHubChip(
                        icon: Icons.warning_amber_rounded,
                        label: s.p5ScamWatchTitle,
                        color: p.optional,
                        onTap: () {
                          Navigator.of(context).push(
                            FadeSlideRoute<void>(
                              builder: (_) => ScamWatchScreen(
                                appController: widget.appController,
                                onOpenSectionSlug: widget.onOpenSectionSlug,
                                onOpenCyberSosId: widget.onOpenCyberSosId,
                              ),
                            ),
                          );
                        },
                      ),
                      _QuickHubChip(
                        icon: Icons.forum_outlined,
                        label: s.p5PlatformSafetyTitle,
                        color: p.deepPurple,
                        onTap: () {
                          Navigator.of(context).push(
                            FadeSlideRoute<void>(
                              builder: (_) => PlatformSafetyScreen(
                                appController: widget.appController,
                                radarController: rc,
                                onOpenSectionSlug: widget.onOpenSectionSlug,
                              ),
                            ),
                          );
                        },
                      ),
                      _QuickHubChip(
                        icon: Icons.notifications_outlined,
                        label: unreadCount > 0
                            ? '${s.p5NotificationCenterTitle} ($unreadCount)'
                            : s.p5NotificationCenterTitle,
                        color: p.gold,
                        onTap: () => _openNotificationCenter(initialTab: 0),
                      ),
                      _QuickHubChip(
                        icon: Icons.tune_rounded,
                        label: s.p5PersonalizeTab,
                        color: p.info,
                        onTap: () => _openNotificationCenter(initialTab: 2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Featured Alert
                  if (featured != null && !rc.hasActiveFilters) ...[
                    Text(s.p5FeaturedAlert, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _AlertCard(
                      alert: featured,
                      featured: true,
                      isAr: isAr,
                      appController: widget.appController,
                      radarController: rc,
                      onTap: () => _openAlertDetail(featured),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Search & Filters
                  TextField(
                    controller: _searchCtrl,
                    onChanged: rc.setSearchQuery,
                    decoration: InputDecoration(
                      hintText: s.p5SearchAlertsHint,
                      prefixIcon: Icon(Icons.search_rounded, color: p.gold),
                      suffixIcon: rc.searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                rc.setSearchQuery('');
                              },
                              icon: Icon(Icons.close_rounded, color: p.sub),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: FilterChip(
                            label: Text(s.p5FilterUnread),
                            selected: rc.unreadOnly,
                            onSelected: rc.setUnreadOnly,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: FilterChip(
                            label: Text(s.p5FilterSaved),
                            selected: rc.savedOnly,
                            onSelected: rc.setSavedOnly,
                          ),
                        ),
                        for (final sev in ThreatSeverity.values)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: ChoiceChip(
                              label: Text(s.p5SeverityLabel(sev.id)),
                              selected: rc.severityFilter == sev,
                              onSelected: (_) => rc.setSeverityFilter(sev),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in ThreatCategory.values)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: ChoiceChip(
                              avatar: Icon(cat.icon, size: 15),
                              label: Text(s.p5CategoryLabel(cat.id), style: const TextStyle(fontSize: 11.5)),
                              selected: rc.categoryFilter == cat,
                              onSelected: (_) => rc.setCategoryFilter(cat),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (rc.hasActiveFilters) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () {
                          _searchCtrl.clear();
                          rc.clearFilters();
                        },
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                        label: Text(s.p5ClearFilters),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Latest Alerts Feed
                  Text(s.p5LatestAlerts, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (filtered.isEmpty)
                    NexaryxEmptyState(
                      icon: Icons.radar_rounded,
                      title: s.p5NoAlertsMatch,
                      subtitle: s.p5OfflineEmptyHint,
                      imageAsset: CyberelleAssets.emptyNoSearchResults,
                    )
                  else
                    for (final alert in filtered) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _AlertCard(
                          alert: alert,
                          featured: false,
                          isAr: isAr,
                          appController: widget.appController,
                          radarController: rc,
                          onTap: () => _openAlertDetail(alert),
                        ),
                      ),
                    ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickHubChip extends StatelessWidget {
  const _QuickHubChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ActionChip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: p.text, fontSize: 11.8, fontWeight: FontWeight.w600),
      ),
      onPressed: onTap,
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.featured,
    required this.isAr,
    required this.appController,
    required this.radarController,
    required this.onTap,
  });

  final ThreatAlert alert;
  final bool featured;
  final bool isAr;
  final AppController appController;
  final ThreatRadarController radarController;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final saved = radarController.isBookmarked(alert.id);
    final read = radarController.isRead(alert.id);
    final rel = radarController.relevanceFor(alert);
    final sevColor = switch (alert.severity) {
      ThreatSeverity.critical || ThreatSeverity.high => p.advanced,
      ThreatSeverity.moderate => p.optional,
      ThreatSeverity.low => p.essential,
      ThreatSeverity.informational => p.info,
    };

    return ScaleTap(
      onTap: onTap,
      scale: 0.98,
      child: NexaryxCard(
        padding: const EdgeInsets.all(14),
        borderColor: featured ? p.gold.withValues(alpha: 0.55) : p.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (alert.imageAsset != null) ...[
                  CyberelleArtBadge(
                    assetPath: alert.imageAsset!,
                    size: 46,
                    radius: 12,
                    fallbackIcon: alert.category.icon,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.title(isAr),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(height: 1.3),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.summary(isAr),
                        maxLines: featured ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.45),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: saved ? s.bookmarked : s.bookmark,
                  onPressed: () => radarController.toggleBookmark(alert.id),
                  icon: Icon(
                    saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: saved ? p.gold : p.sub,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: sevColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s.p5SeverityLabel(alert.severity.id),
                    style: TextStyle(color: sevColor, fontSize: 10.6, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  alert.sourceOrg,
                  style: TextStyle(color: p.gold, fontSize: 11, fontWeight: FontWeight.w700),
                ),
                Text(
                  alert.publishedAt.toIso8601String().split('T').first,
                  style: TextStyle(color: p.sub, fontSize: 10.8),
                ),
                if (rel == ThreatRelevance.highlyRelevant)
                  Text(
                    s.p5RelevanceLabel(rel.id),
                    style: TextStyle(color: p.info, fontSize: 10.6, fontWeight: FontWeight.w700),
                  ),
                if (!read)
                  Text(
                    s.p5UnreadBadge,
                    style: TextStyle(color: p.deepPurple, fontSize: 10.6, fontWeight: FontWeight.w700),
                  ),
                if (alert.isExpired)
                  Text(
                    s.p5ExpiredBadge,
                    style: TextStyle(color: p.optional, fontSize: 10.6, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
