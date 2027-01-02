import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/presentation/avatar_catalog.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../data/models/bundle_models.dart';
import '../../data/models/story_models.dart';
import '../../data/repositories/content_repository.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_settings_screen.dart';
import '../basirah/basirah_status_helper.dart';
import '../biometric/biometric_auth_controller.dart';
import '../gamification/gamification_controller.dart';
import '../gamification/gamification_models.dart';
import '../notifications/notification_scope.dart';
import '../notifications/notification_settings_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../account/account_coordinator.dart';
import 'developer_screen.dart';
import 'theme_studio.dart';
import 'theme_studio_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.updateController,
    this.biometricGateway,
    this.basirahController,
    this.gamificationController,
    this.accountCoordinator,
    this.onOpenAchievementsXp,
    this.onOpenThreatPreferences,
    this.onOpenNotificationRoute,
    required this.onOpenSection,
    this.onOpenLesson,
    required this.onOpenArticle,
    this.onOpenStory,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final BasirahController? basirahController;
  final GamificationController? gamificationController;
  final AccountCoordinator? accountCoordinator;
  final VoidCallback? onOpenAchievementsXp;
  final VoidCallback? onOpenThreatPreferences;
  final void Function(dynamic route)? onOpenNotificationRoute;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final void Function(GuideArticle article) onOpenArticle;
  final void Function(CyberStory story)? onOpenStory;

  static const _repoUrl = 'https://github.com/omairalattab503-web/personal-security-checklist-omair';
  static const _latestReleaseUrl =
      'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/latest';

  Future<void> _handleBiometricToggle(BuildContext context, bool enable) async {
    final s = controller.strings;
    final messenger = ScaffoldMessenger.of(context);
    final bio = BiometricAuthenticationController(gateway: biometricGateway);
    try {
      if (!enable) {
        final availability = await bio.checkAvailability();
        if (!context.mounted) return;
        if (availability.isReady) {
          final verified = await bio.authenticate(reason: s.cgDisableAuthReason);
          if (!context.mounted) return;
          if (!verified) {
            final msg = switch (bio.state) {
              BiometricAuthState.lockedOut => s.cgLockedOutBody,
              BiometricAuthState.permanentlyLockedOut => s.cgPermLockedBody,
              BiometricAuthState.notEnrolled => s.cgNotEnrolledBody,
              BiometricAuthState.unavailable => s.cgUnavailableBody,
              _ => s.cgFailedBody,
            };
            messenger.showSnackBar(SnackBar(content: Text(msg)));
            return;
          }
        } else {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(s.cgRecoveryDisableTitle),
              content: Text(s.cgRecoveryDisableBody),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(s.confirm),
                ),
              ],
            ),
          );
          if (confirmed != true || !context.mounted) return;
        }
        await controller.setBiometricLockEnabled(false);
        if (context.mounted) {
          messenger.showSnackBar(SnackBar(content: Text(s.cgDisabledSnack)));
        }
        return;
      }

      final availability = await bio.checkAvailability();
      if (!context.mounted) return;
      if (!availability.isReady) {
        final msg = (!availability.isSupported || !availability.canCheck)
            ? s.cgUnavailableBody
            : s.cgNotEnrolledBody;
        messenger.showSnackBar(SnackBar(content: Text(msg)));
        return;
      }

      final agreed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.cgConsentTitle),
          content: Text(s.cgConsentBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.cgConsentConfirm),
            ),
          ],
        ),
      );
      if (agreed != true || !context.mounted) return;

      final verified = await bio.verifyForFirstTimeActivation(reason: s.cgAuthReason);
      if (!context.mounted) return;
      if (verified) {
        await controller.setBiometricLockEnabled(true);
        messenger.showSnackBar(SnackBar(content: Text(s.cgEnabledSnack)));
      } else {
        final msg = switch (bio.state) {
          BiometricAuthState.lockedOut => s.cgLockedOutBody,
          BiometricAuthState.permanentlyLockedOut => s.cgPermLockedBody,
          BiometricAuthState.notEnrolled => s.cgNotEnrolledBody,
          BiometricAuthState.unavailable => s.cgUnavailableBody,
          _ => s.cgFailedBody,
        };
        messenger.showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      bio.dispose();
    }
  }

  void _editDisplayName(BuildContext context) {
    final s = controller.strings;
    final textCtrl = TextEditingController(text: controller.displayName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.editNameTitle),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          maxLength: 32,
          decoration: InputDecoration(hintText: s.editNameHint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () async {
              await controller.setDisplayName(textCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.save),
          ),
        ],
      ),
    ).whenComplete(textCtrl.dispose);
  }

  void _showBookmarksSheet(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final items = controller.bookmarkedItems;
    final articles = controller.bookmarkedArticles;
    final stories = controller.bookmarkedStories;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  GradientMedallion(
                    icon: Icons.bookmark_rounded,
                    colors: [p.gold, p.goldDeep],
                    size: 36,
                    iconSize: 19,
                    radius: 11,
                  ),
                  const SizedBox(width: 10),
                  Text(s.bookmarksTitle, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: items.isEmpty && articles.isEmpty && stories.isEmpty
                  ? NexaryxEmptyState(
                      icon: Icons.bookmark_border_rounded,
                      title: s.noBookmarks,
                    )
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(12),
                      children: [
                        for (final story in stories)
                          ListTile(
                            leading: Icon(Icons.auto_stories_rounded, color: p.gold),
                            title: Text(story.title(controller.isAr)),
                            subtitle: Text(s.storiesSectionTitle),
                            onTap: () {
                              Navigator.pop(ctx);
                              onOpenStory?.call(story);
                            },
                          ),
                        for (final hit in items)
                          ListTile(
                            leading: Icon(Icons.auto_stories_outlined, color: p.gold),
                            title: Text(hit.item.copy(controller.isAr).point),
                            subtitle: Text(hit.section.copy(controller.isAr).title),
                            onTap: () {
                              Navigator.pop(ctx);
                              if (onOpenLesson != null) {
                                onOpenLesson!(hit.section, hit.item);
                              } else {
                                onOpenSection(hit.section, highlightItemId: hit.item.id);
                              }
                            },
                          ),
                        for (final article in articles)
                          ListTile(
                            leading: Icon(Icons.menu_book_outlined, color: p.gold),
                            title: Text(article.copy(controller.isAr).title),
                            subtitle: Text(s.tabArticles),
                            onTap: () {
                              Navigator.pop(ctx);
                              onOpenArticle(article);
                            },
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    final s = controller.strings;
    final p = NexaryxPalette.of(context);
    final jsonText = controller.exportBackupJson();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.exportProgress),
        content: SizedBox(
          width: double.maxFinite,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 260),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                jsonText,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: NexaryxTheme.monoFamily,
                  fontSize: 11.5,
                  color: p.text,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.copied)));
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: Text(s.copyJson),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    final s = controller.strings;
    final textController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.importProgress),
        content: TextField(
          controller: textController,
          maxLines: 8,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(hintText: s.pasteJsonHint),
          style: const TextStyle(fontFamily: NexaryxTheme.monoFamily, fontSize: 12),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () async {
              final ok = await controller.importBackupJson(textController.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? s.backupRestored : s.invalidBackup)),
                );
              }
            },
            child: Text(s.restoreConfirm),
          ),
        ],
      ),
    ).whenComplete(textController.dispose);
  }

  void _showAvatarPickerSheet(BuildContext context) {
    final s = controller.strings;
    final p = NexaryxPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: p.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: controller,
        builder: (ctx, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.settingsAvatarPickerTitle,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final preset in AvatarCatalog.presets)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          controller.setAvatarPresetId(preset.id);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          width: 72,
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: controller.avatarPresetId == preset.id
                                  ? preset.gradient.first
                                  : p.line,
                              width: controller.avatarPresetId == preset.id ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CyberelleAvatarBadge(avatarPresetId: preset.id, radius: 18),
                              const SizedBox(height: 4),
                              Text(
                                preset.label(controller.isAr),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10, color: p.text),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    controller.setAvatarPresetId(null);
                    Navigator.pop(ctx);
                  },
                  child: Text(s.obAvatarSkip),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    final s = controller.strings;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.resetConfirmTitle),
        content: Text(s.resetConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () async {
              await controller.resetProgress();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _openLicenses(BuildContext context) async {
    final notices = await ContentRepository().loadNotices();
    if (!context.mounted) return;
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(controller.strings.creditsLicenses)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                notices,
                style: const TextStyle(
                  fontFamily: NexaryxTheme.monoFamily,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final bookmarkCount = controller.bookmarks.length;
    final stats = controller.overallStats;
    final achievements = controller.achievements;
    final profileName = controller.displayName.isEmpty
        ? s.defaultProfileName
        : controller.displayName;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // Personal Profile Header Card
          NexaryxCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.panel, p.lavender.withValues(alpha: p.brightness == Brightness.dark ? 0.5 : 0.72)],
            ),
            borderColor: p.stroke,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: p.brandGradient),
                      ),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: p.panel,
                        child: ClipOval(
                          child: Image.asset(
                            CyberelleAssets.mascotPortrait,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0.0, -0.85),
                            cacheWidth: 168,
                            errorBuilder: (_, __, ___) => const NexaryxLogo(
                              size: 32,
                              variant: NexaryxLogoVariant.standalone,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  profileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.editNameTitle,
                                onPressed: () => _editDisplayName(context),
                                icon: Icon(Icons.edit_outlined, size: 17, color: p.gold),
                              ),
                            ],
                          ),
                          Text(
                            s.securityRankLabel(controller.securityRankIndex),
                            style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _StatPill(value: '${stats.done}', label: s.statCompleted, color: p.essential),
                    const SizedBox(width: 10),
                    _StatPill(value: '${controller.viewedCount}', label: s.statViewed, color: p.info),
                    const SizedBox(width: 10),
                    _StatPill(value: '$bookmarkCount', label: s.statSaved, color: p.gold),
                  ],
                ),
                if (gamificationController != null)
                  ListenableBuilder(
                    listenable: gamificationController!,
                    builder: (context, _) {
                      final gc = gamificationController!;
                      final lvl = gc.userLevel;
                      final lp = gc.learningProgress;
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: onOpenAchievementsXp,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: p.surface.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(lvl.current.icon, size: 17, color: p.gold),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${s.levelLabel(lvl.current.level)} · ${lvl.current.title(controller.isAr)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Text(
                                      '${lvl.totalXp} XP',
                                      style: TextStyle(
                                        color: p.gold,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: lvl.progress,
                                    minHeight: 5,
                                    color: p.gold,
                                    backgroundColor: p.track,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${s.journeyPathwaysCompleted(lp.completedPathways, lp.pathways.length)} · ${gc.unlockedBadgesCount}/${AchievementCatalog.all.length} ${s.badgesSectionTitle}',
                                  style: TextStyle(color: p.sub, fontSize: 11.2, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Achievements Showcase
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(s.achievementsTitle, style: Theme.of(context).textTheme.titleMedium),
              if (onOpenAchievementsXp != null)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onOpenAchievementsXp,
                  child: Text(
                    s.viewAllAchievements,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.gold, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Image.asset(
                'assets/images/cyberelle/cyberelle_celebration.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(0.55, -0.25),
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: (112 * ts).roundToDouble(),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: achievements.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final badge = achievements[idx];
                return SizedBox(
                  width: (98 * ts).clamp(98, 128).toDouble(),
                  child: NexaryxCard(
                    padding: const EdgeInsets.all(10),
                    borderColor: badge.unlocked ? badge.colors.first.withValues(alpha: 0.55) : p.line,
                    child: Opacity(
                      opacity: badge.unlocked ? 1.0 : 0.45,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GradientMedallion(
                            icon: badge.icon,
                            colors: badge.unlocked ? badge.colors : [p.track, p.track],
                            size: 42,
                            iconSize: 21,
                            radius: 14,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.achievementTitle(badge.id),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.text),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          // Privacy banner
          NexaryxCard(
            gradient: LinearGradient(colors: p.softGradient),
            borderColor: p.stroke,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, color: p.gold, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.privacyTitle, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.deepPurple)),
                      const SizedBox(height: 3),
                      Text(s.privacyNote, style: TextStyle(color: p.sub, fontSize: 12.8, height: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Cyber Guardian Biometric Lock Card
          Card(
            child: SwitchListTile(
              secondary: GradientMedallion(
                icon: Icons.fingerprint_rounded,
                colors: p.brandGradient,
                size: 38,
                iconSize: 20,
                radius: 12,
              ),
              title: Text(
                s.cgSettingsTitle,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
              subtitle: Text(
                s.cgSettingsSubtitle,
                style: TextStyle(color: p.sub, fontSize: 12),
              ),
              value: controller.biometricLockEnabled,
              onChanged: (next) => _handleBiometricToggle(context, next),
            ),
          ),
          if (NotificationScope.maybeOf(context) != null) ...[
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: NotificationScope.maybeOf(context)!,
              builder: (context, _) {
                final nc = NotificationScope.maybeOf(context)!;
                final statusText = switch (nc.permissionStatus) {
                  _ when nc.permissionStatus.isGranted && nc.preferences.pushEnabled =>
                    s.m8StatusAuthorized,
                  _ when nc.permissionStatus.name == 'denied' => s.m8StatusDenied,
                  _ when nc.permissionStatus.name == 'unavailable' => s.m8StatusUnavailable,
                  _ => s.m8StatusNotDetermined,
                };
                return Card(
                  child: ListTile(
                    leading: GradientMedallion(
                      icon: Icons.notifications_active_rounded,
                      colors: [p.info, p.accentSecondary],
                      size: 38,
                      iconSize: 20,
                      radius: 12,
                    ),
                    title: Text(
                      s.m8NotifTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    subtitle: Text(
                      nc.unreadCount > 0
                          ? '$statusText · ${s.m8InboxUnreadCount(nc.unreadCount)}'
                          : '$statusText · ${s.m8NotifSubtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.sub, fontSize: 12),
                    ),
                    trailing: Icon(
                      controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                      color: p.sub,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        FadeSlideRoute<void>(
                          builder: (_) => NotificationSettingsScreen(
                            appController: controller,
                            notificationController: nc,
                            onOpenRoute: (route) {
                              Navigator.of(context).popUntil((r) => r.isFirst);
                              onOpenNotificationRoute?.call(route);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
          if (basirahController != null) ...[
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: basirahController!,
              builder: (context, _) {
                final bc = basirahController!;
                final (statusText, _, statusColor) =
                    basirahConnectionVisual(bc.connectionState, s, p);
                return Card(
                  child: ListTile(
                    leading: GradientMedallion(
                      icon: Icons.auto_awesome_rounded,
                      colors: p.brandGradient,
                      size: 38,
                      iconSize: 20,
                      radius: 12,
                    ),
                    title: Text(
                      s.basirahSettingsTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    subtitle: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: bc.isReady ? p.essential : statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            bc.isReady && bc.selectedModel != null
                                ? '${s.basirahOnlineLabel} · ${bc.selectedModel!.displayName}'
                                : statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    trailing: Icon(
                      controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                      color: p.sub,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        FadeSlideRoute<void>(
                          builder: (_) => BasirahSettingsScreen(
                            basirahController: bc,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 16),

          // Optional Privacy-First Account & Cloud Sync card (Phase 02)
          if (accountCoordinator != null) ...[
            ListenableBuilder(
              listenable: accountCoordinator!.authController,
              builder: (context, _) {
                final ac = accountCoordinator!.authController;
                final user = ac.currentUser;
                final isSignedIn = user != null;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GradientMedallion(
                              icon: isSignedIn
                                  ? Icons.verified_user_rounded
                                  : Icons.person_outline_rounded,
                              colors: [p.gold, p.accentSecondary],
                              size: 36,
                              iconSize: 19,
                              radius: 12,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.accountSectionTitle,
                                    style: Theme.of(context).textTheme.titleSmall,
                                  ),
                                  Text(
                                    isSignedIn
                                        ? (user.displayName.isNotEmpty
                                            ? user.displayName
                                            : (user.email ?? 'CYBERELLE'))
                                        : s.accountGuestBadge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.sub, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isSignedIn ? s.accountSectionSubtitle : s.accountGuestBody,
                          style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        NexaryxGradientButton(
                          key: const ValueKey('settings-account-cta-btn'),
                          label: isSignedIn ? s.accountManageCta : s.accountSignInCta,
                          icon: isSignedIn
                              ? Icons.manage_accounts_rounded
                              : Icons.login_rounded,
                          expanded: true,
                          onPressed: () {
                            if (isSignedIn) {
                              accountCoordinator!.openAccountCenter(context);
                            } else {
                              accountCoordinator!.openAuthFlow(context);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],

          // Language, Theme & Typography Studio card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.language, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text(
                          'العربية',
                          style: TextStyle(
                            fontFamily: NexaryxTheme.defaultLabelFont,
                            fontFamilyFallback: NexaryxTheme.fontFallback,
                          ),
                        ),
                      ),
                      ButtonSegment(value: false, label: Text('English')),
                    ],
                    selected: {controller.isAr},
                    onSelectionChanged: (sel) => controller.setLanguage(sel.first),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      GradientMedallion(
                        icon: Icons.palette_rounded,
                        colors: [p.gold, p.accentSecondary],
                        size: 32,
                        iconSize: 17,
                        radius: 10,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.themeStudioTitle, style: Theme.of(context).textTheme.titleSmall),
                            Text(s.themeStudioSubtitle, style: TextStyle(color: p.sub, fontSize: 11.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final activeDef =
                          CyberelleThemeRegistry.byId(controller.themeId);
                      final activeTokens = CyberelleSurfaceTokens.of(context);
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              activeTokens.screenBackdropStart,
                              activeTokens.screenBackdropEnd,
                            ],
                          ),
                          border: Border.all(color: p.stroke),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                for (final sw in activeDef.previewSwatches) ...[
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: sw,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: p.panel,
                                        width: 1.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                const Spacer(),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.panel,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: p.line),
                                    ),
                                    child: Text(
                                      '${activeDef.isLight ? s.themeFilterLight : s.themeFilterDark} · ${s.themeCollectionName(activeDef.collection)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.gold,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              activeDef.name(controller.isAr),
                              style: TextStyle(
                                fontFamily: NexaryxTheme.displayFontOf(context),
                                color: p.text,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activeDef.tagline(controller.isAr),
                              style: TextStyle(color: p.sub, fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            NexaryxGradientButton(
                              label: s.themeStudioExploreCta,
                              icon: Icons.palette_rounded,
                              expanded: true,
                              onPressed: () {
                                Navigator.of(context).push(
                                  FadeSlideRoute<void>(
                                    builder: (_) => ThemeStudioScreen(
                                      controller: controller,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      GradientMedallion(
                        icon: Icons.text_fields_rounded,
                        colors: [p.accentSecondary, p.info],
                        size: 32,
                        iconSize: 17,
                        radius: 10,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.fontStudioTitle, style: Theme.of(context).textTheme.titleSmall),
                            Text(s.fontStudioSubtitle, style: TextStyle(color: p.sub, fontSize: 11.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FontStyleGrid(controller: controller),
                  if (!controller.isAr) ...[
                    const SizedBox(height: 8),
                    Text(
                      s.fontEnglishPairingNote,
                      style: TextStyle(color: p.sub, fontSize: 11.5, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Bookmarks & Backup
          Card(
            child: Column(
              children: [
                if (onOpenThreatPreferences != null) ...[
                  ListTile(
                    leading: Icon(Icons.radar_rounded, color: p.gold),
                    title: Text(s.p5ProfileRadarTile, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(s.p5ProfileRadarSubtitle, style: TextStyle(color: p.sub, fontSize: 12.2)),
                    trailing: Icon(
                      controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                      color: p.sub,
                    ),
                    onTap: onOpenThreatPreferences,
                  ),
                  const Divider(),
                ],
                ListTile(
                  leading: Icon(Icons.bookmark_rounded, color: p.gold),
                  title: Text(s.bookmarksTitle, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(s.bookmarksCount(bookmarkCount), style: TextStyle(color: p.sub)),
                  trailing: Icon(
                    controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                  ),
                  onTap: () => _showBookmarksSheet(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.upload_file_rounded, color: p.gold),
                  title: Text(s.exportProgress, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => _showExportDialog(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.download_rounded, color: p.gold),
                  title: Text(s.importProgress, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => _showImportDialog(context),
                ),
                const Divider(),
                ListTile(
                  leading: CyberelleAvatarBadge(
                    avatarPresetId: controller.avatarPresetId,
                    radius: 16,
                    showBrandRing: false,
                  ),
                  title: Text(
                    s.settingsAvatarPickerTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showAvatarPickerSheet(context),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.auto_awesome_outlined, color: p.gold),
                  title: Text(
                    s.settingsPersonalizeTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.settingsPersonalizeSubtitle,
                    style: TextStyle(fontSize: 12, color: p.sub),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      FadeSlideRoute<void>(
                        builder: (_) => OnboardingScreen(
                          controller: controller,
                          updateController: updateController,
                          isReplay: true,
                        ),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.delete_outline_rounded, color: p.advanced),
                  title: Text(
                    s.resetProgress,
                    style: TextStyle(color: p.advanced, fontWeight: FontWeight.w600),
                  ),
                  onTap: () => _confirmReset(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // About, Auto-Updates & Developer
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(s.aboutSection, style: TextStyle(color: p.gold, fontWeight: FontWeight.w700)),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.asset(
                    'assets/images/cyberelle/cyberelle_hero_wide.webp',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.55, -0.2),
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/app_icon_preview.webp',
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.aboutPlatform, style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 6),
                            Text(s.aboutPlatformBody, style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.55)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                if (!(updateController?.isPlayDistribution ?? UpdateController.isPlayChannel)) ...[
                  SwitchListTile(
                    secondary: Icon(Icons.autorenew_rounded, color: p.gold),
                    title: Text(s.autoUpdateTitle, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(s.autoUpdateSubtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
                    value: controller.autoUpdateEnabled,
                    onChanged: controller.setAutoUpdateEnabled,
                  ),
                  const Divider(),
                  _UpdateCheckTile(
                    controller: controller,
                    updateController: updateController,
                    latestReleaseUrl: _latestReleaseUrl,
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.open_in_new_rounded, color: p.sub, size: 20),
                    title: Text(s.openReleasesPage, style: const TextStyle(fontWeight: FontWeight.w500)),
                    onTap: () async {
                      final ok = await LinkLauncher.openExternal(_latestReleaseUrl);
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
                      }
                    },
                  ),
                ] else
                  ListTile(
                    leading: Icon(Icons.verified_rounded, color: p.essential),
                    title: Text(s.checkUpdates, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(s.playUpdatesManagedNotice, style: TextStyle(color: p.sub, fontSize: 12.5)),
                  ),
                const Divider(),
                ListTile(
                  leading: const CircleAvatar(
                    radius: 18,
                    backgroundImage: AssetImage('assets/images/omair-alattab.webp'),
                  ),
                  title: Text(s.meetDeveloper, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(s.developerSubtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
                  trailing: Icon(
                    controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      FadeSlideRoute<void>(
                        builder: (_) => DeveloperScreen(controller: controller),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.code_rounded, color: p.gold),
                  title: Text(s.githubRepo, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () async {
                    final ok = await LinkLauncher.openExternal(_repoUrl);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.description_outlined, color: p.gold),
                  title: Text(s.creditsLicenses, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Icon(
                    controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                  ),
                  onTap: () => _openLicenses(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'CYBERELLE · ${s.versionLabel} ${UpdateController.currentVersion} (${UpdateController.currentBuildNumber})',
              style: TextStyle(color: p.sub, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.line),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: NexaryxTheme.displayFontOf(context),
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.sub, fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpdateCheckTile extends StatelessWidget {
  const _UpdateCheckTile({
    required this.controller,
    required this.updateController,
    required this.latestReleaseUrl,
  });

  final AppController controller;
  final UpdateController? updateController;
  final String latestReleaseUrl;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final uc = updateController;

    if (uc == null) {
      return ListTile(
        leading: Icon(Icons.system_update_rounded, color: p.gold),
        title: Text(s.checkUpdates, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(s.checkUpdatesSubtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
        onTap: () => LinkLauncher.openExternal(latestReleaseUrl),
      );
    }

    return ListenableBuilder(
      listenable: uc,
      builder: (context, _) {
        final pct = (uc.downloadProgress * 100).round();
        final subtitle = switch (uc.status) {
          UpdateStatus.checking => s.checkingUpdates,
          UpdateStatus.upToDate => s.upToDate,
          UpdateStatus.available => s.updateAvailable(uc.manifest?.version ?? ''),
          UpdateStatus.downloading => s.downloadingUpdate(pct),
          UpdateStatus.readyToInstall => s.updateReady,
          UpdateStatus.awaitingPermission => s.allowInstallSubtitle,
          UpdateStatus.error => s.updateError,
          UpdateStatus.idle => s.checkUpdatesSubtitle,
        };

        final trailing = uc.status == UpdateStatus.checking || uc.status == UpdateStatus.downloading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  value: uc.status == UpdateStatus.downloading && uc.downloadProgress > 0
                      ? uc.downloadProgress
                      : null,
                ),
              )
            : Icon(
                controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: p.sub,
              );

        return ListTile(
          leading: Icon(Icons.system_update_rounded, color: p.gold),
          title: Text(s.checkUpdates, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
          trailing: trailing,
          onTap: () {
            switch (uc.status) {
              case UpdateStatus.readyToInstall:
                uc.installDownloadedApk();
              case UpdateStatus.awaitingPermission:
                uc.openInstallPermissionSettings();
              case UpdateStatus.available:
                if (uc.manifest != null) {
                  uc.downloadAndInstall(uc.manifest!);
                } else {
                  uc.checkForUpdates(automatic: false);
                }
              case UpdateStatus.checking || UpdateStatus.downloading:
                break;
              case UpdateStatus.idle || UpdateStatus.upToDate || UpdateStatus.error:
                uc.checkForUpdates(automatic: false);
            }
          },
        );
      },
    );
  }
}
