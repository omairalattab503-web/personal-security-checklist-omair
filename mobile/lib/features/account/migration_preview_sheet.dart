import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/design_system.dart';
import 'migration_service.dart';

/// Displays the transparent Guest-to-Account Migration Preview before ANY
/// local Tier 2 data is uploaded to Cloud Firestore.
Future<MigrationChoice?> showMigrationPreviewSheet({
  required BuildContext context,
  required AppStrings strings,
  required GuestMigrationSummary summary,
  bool showFailureBanner = false,
}) {
  return showModalBottomSheet<MigrationChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => MigrationPreviewBody(
      strings: strings,
      summary: summary,
      showFailureBanner: showFailureBanner,
      onSelected: (choice) => Navigator.of(ctx).pop(choice),
    ),
  );
}

class MigrationPreviewBody extends StatelessWidget {
  const MigrationPreviewBody({
    super.key,
    required this.strings,
    required this.summary,
    required this.onSelected,
    this.showFailureBanner = false,
  });

  final AppStrings strings;
  final GuestMigrationSummary summary;
  final ValueChanged<MigrationChoice> onSelected;
  final bool showFailureBanner;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = strings;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_sync_rounded, color: p.gold, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.migrationTitle,
                    style: TextStyle(
                      fontFamily: NexaryxTheme.displayFontOf(context),
                      color: p.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.migrationSubtitle,
              style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.4),
            ),

            if (showFailureBanner) ...[
              const SizedBox(height: 12),
              Container(
                key: const ValueKey('migration-failure-banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.advanced.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.advanced.withValues(alpha: 0.45)),
                ),
                child: Text(
                  s.migrationFailedBanner,
                  style: TextStyle(color: p.text, fontSize: 12.2, height: 1.4),
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Tier 2 summary card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.migrationTier2Heading,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _CountPill(icon: Icons.check_circle_outline, label: s.migrationStatCompleted(summary.completedLessons)),
                      _CountPill(icon: Icons.bookmark_border_rounded, label: s.migrationStatBookmarks(summary.bookmarks)),
                      _CountPill(icon: Icons.menu_book_outlined, label: s.migrationStatStories(summary.readStories)),
                      _CountPill(icon: Icons.bolt_rounded, label: s.migrationStatXp(summary.totalXp)),
                      _CountPill(icon: Icons.emoji_events_outlined, label: s.migrationStatAchievements(summary.achievements)),
                      if (summary.threatBookmarks > 0)
                        _CountPill(icon: Icons.radar_rounded, label: s.migrationStatThreatSaved(summary.threatBookmarks)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Tier 1 device-only reassurance card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.essential.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.essential.withValues(alpha: 0.40)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_rounded, size: 17, color: p.essential),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.migrationTier1Heading,
                          style: TextStyle(
                            color: p.essential,
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.migrationTier1Items,
                    style: TextStyle(color: p.text, fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Three explicit choices
            NexaryxGradientButton(
              key: const ValueKey('migration-merge-btn'),
              label: s.migrationMergeBtn,
              icon: Icons.merge_type_rounded,
              expanded: true,
              onPressed: () => onSelected(MigrationChoice.mergeAndEnableSync),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('migration-cloud-only-btn'),
              onPressed: () => onSelected(MigrationChoice.useCloudOnly),
              icon: const Icon(Icons.cloud_download_outlined, size: 18),
              label: Text(
                s.migrationCloudOnlyBtn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              key: const ValueKey('migration-no-sync-btn'),
              onPressed: () => onSelected(MigrationChoice.signInWithoutSync),
              icon: const Icon(Icons.phonelink_lock_rounded, size: 18),
              label: Text(
                s.migrationNoSyncBtn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: p.gold),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.text,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
