import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/link_launcher.dart';
import '../../data/models/bundle_models.dart';
import '../../data/repositories/content_repository.dart';
import '../../state/app_controller.dart';
import 'developer_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onOpenSection,
    required this.onOpenArticle,
  });

  final AppController controller;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final void Function(GuideArticle article) onOpenArticle;

  static const _repoUrl = 'https://github.com/omairalattab503-web/personal-security-checklist-omair';
  static const _latestReleaseUrl =
      'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/latest';
  static const _appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  void _showBookmarksSheet(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final items = controller.bookmarkedItems;
    final articles = controller.bookmarkedArticles;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.bookmark_rounded, color: p.gold),
                  const SizedBox(width: 8),
                  Text(s.bookmarksTitle, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: items.isEmpty && articles.isEmpty
                  ? Center(child: Text(s.noBookmarks, style: TextStyle(color: p.sub)))
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(12),
                      children: [
                        for (final hit in items)
                          ListTile(
                            leading: Icon(Icons.check_box_outlined, color: p.gold),
                            title: Text(hit.item.copy(controller.isAr).point),
                            subtitle: Text(hit.section.copy(controller.isAr).title),
                            onTap: () {
                              Navigator.pop(ctx);
                              onOpenSection(hit.section, highlightItemId: hit.item.id);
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
              borderRadius: BorderRadius.circular(10),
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
      MaterialPageRoute<void>(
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
    final bookmarkCount = controller.bookmarks.length;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Privacy banner
          Card(
            color: p.tint,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: p.stroke),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, color: p.gold, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.privacyTitle, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.gold)),
                        const SizedBox(height: 4),
                        Text(s.privacyNote, style: TextStyle(color: p.sub, fontSize: 13, height: 1.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Language & Theme card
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
                      ButtonSegment(value: true, label: Text('العربية')),
                      ButtonSegment(value: false, label: Text('English')),
                    ],
                    selected: {controller.isAr},
                    onSelectionChanged: (sel) => controller.setLanguage(sel.first),
                  ),
                  const SizedBox(height: 18),
                  Text(s.theme, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(value: ThemeMode.dark, label: Text(s.themeDark)),
                      ButtonSegment(value: ThemeMode.light, label: Text(s.themeLight)),
                      ButtonSegment(value: ThemeMode.system, label: Text(s.themeSystem)),
                    ],
                    selected: {controller.themeMode},
                    onSelectionChanged: (sel) => controller.setThemeMode(sel.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Bookmarks & Backup
          Card(
            child: Column(
              children: [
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

          // About & Developer
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(s.aboutSection, style: TextStyle(color: p.gold, fontWeight: FontWeight.w700)),
          ),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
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
                ListTile(
                  leading: Icon(Icons.system_update_rounded, color: p.gold),
                  title: Text(s.checkUpdates, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(s.checkUpdatesSubtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
                  trailing: Icon(
                    controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                  ),
                  onTap: () async {
                    final ok = await LinkLauncher.openExternal(_latestReleaseUrl);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundImage: const AssetImage('assets/images/omair-alattab.webp'),
                  ),
                  title: Text(s.meetDeveloper, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(s.developerSubtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
                  trailing: Icon(
                    controller.isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: p.sub,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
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
              'NEXARYX · ${s.versionLabel} $_appVersion',
              style: TextStyle(color: p.sub, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
