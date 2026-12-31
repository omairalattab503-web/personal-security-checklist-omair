import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../articles/article_detail_screen.dart';
import '../articles/articles_screen.dart';
import '../checklists/checklists_screen.dart';
import '../checklists/section_detail_screen.dart';
import '../home/home_screen.dart';
import '../settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    this.updateController,
  });

  final AppController controller;
  final UpdateController? updateController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.updateController?.addListener(_onUpdateChanged);
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.updateController != widget.updateController) {
      oldWidget.updateController?.removeListener(_onUpdateChanged);
      widget.updateController?.addListener(_onUpdateChanged);
    }
  }

  @override
  void dispose() {
    widget.updateController?.removeListener(_onUpdateChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.updateController?.onAppResumed();
    }
  }

  void _onUpdateChanged() {
    final uc = widget.updateController;
    if (uc == null || !mounted) return;
    if (uc.contentJustUpdated) {
      uc.consumeContentUpdatedFlag();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.strings.contentSyncedSnack)),
      );
    }
  }

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    setState(() => _tabIndex = index);
  }

  void _openSection(SecuritySection section, {String? highlightItemId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SectionDetailScreen(
          controller: widget.controller,
          section: section,
          highlightItemId: highlightItemId,
          onInternalRoute: _handleInternalRoute,
        ),
      ),
    );
  }

  void _openArticle(GuideArticle article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailScreen(
          controller: widget.controller,
          article: article,
          onInternalRoute: _handleInternalRoute,
        ),
      ),
    );
  }

  void _handleInternalRoute(String rawRoute) {
    final cleaned = rawRoute.split('#').first.split('?').first.trim();
    final parts = cleaned.split('/').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return;

    if (parts.first == 'checklist') {
      if (parts.length >= 2) {
        final section = widget.controller.bundle.sectionBySlug(parts[1]);
        if (section != null) {
          _openSection(section);
          return;
        }
      }
      Navigator.of(context).popUntil((r) => r.isFirst);
      _selectTab(1);
      return;
    }

    if (parts.first == 'article') {
      if (parts.length >= 2) {
        final article = widget.controller.bundle.articleBySlug(parts[1]);
        if (article != null) {
          _openArticle(article);
          return;
        }
      }
      Navigator.of(context).popUntil((r) => r.isFirst);
      _selectTab(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final uc = widget.updateController;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        return Scaffold(
          body: Column(
            children: [
              if (uc != null)
                ListenableBuilder(
                  listenable: uc,
                  builder: (context, _) {
                    if (!uc.showBanner) return const SizedBox.shrink();
                    return _AutoUpdateBanner(
                      controller: widget.controller,
                      updateController: uc,
                    );
                  },
                ),
              Expanded(
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    HomeScreen(
                      controller: widget.controller,
                      onOpenChecklistsTab: () => _selectTab(1),
                      onOpenSection: _openSection,
                    ),
                    ChecklistsScreen(
                      controller: widget.controller,
                      onOpenSection: _openSection,
                    ),
                    ArticlesScreen(
                      controller: widget.controller,
                      onOpenArticle: _openArticle,
                    ),
                    SettingsScreen(
                      controller: widget.controller,
                      updateController: uc,
                      onOpenSection: _openSection,
                      onOpenArticle: _openArticle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.line)),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: _selectTab,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.dashboard_outlined),
                  selectedIcon: const Icon(Icons.dashboard_rounded),
                  label: s.tabHome,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.checklist_outlined),
                  selectedIcon: const Icon(Icons.checklist_rounded),
                  label: s.tabChecklists,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.menu_book_outlined),
                  selectedIcon: const Icon(Icons.menu_book_rounded),
                  label: s.tabArticles,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.tune_outlined),
                  selectedIcon: const Icon(Icons.tune_rounded),
                  label: s.tabSettings,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AutoUpdateBanner extends StatelessWidget {
  const _AutoUpdateBanner({
    required this.controller,
    required this.updateController,
  });

  final AppController controller;
  final UpdateController updateController;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final uc = updateController;
    final pct = (uc.downloadProgress * 100).round();
    final version = uc.manifest?.version ?? '';

    late final IconData icon;
    late final String title;
    String? subtitle;
    String? actionLabel;
    VoidCallback? onAction;

    switch (uc.status) {
      case UpdateStatus.downloading:
        icon = Icons.downloading_rounded;
        title = s.downloadingUpdate(pct);
      case UpdateStatus.readyToInstall:
        icon = Icons.system_update_rounded;
        title = s.updateReady;
        subtitle = version.isNotEmpty ? 'v$version' : null;
        actionLabel = s.installNow;
        onAction = uc.installDownloadedApk;
      case UpdateStatus.awaitingPermission:
        icon = Icons.security_update_warning_rounded;
        title = s.allowInstallTitle;
        subtitle = s.allowInstallSubtitle;
        actionLabel = s.allowPermissionBtn;
        onAction = uc.openInstallPermissionSettings;
      case UpdateStatus.available:
        icon = Icons.system_update_alt_rounded;
        title = s.updateAvailable(version);
        actionLabel = s.downloadAndInstall;
        onAction = uc.manifest == null ? null : () => uc.downloadAndInstall(uc.manifest!);
      default:
        return const SizedBox.shrink();
    }

    return Material(
      color: p.tint,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.stroke)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, color: p.gold, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            style: TextStyle(color: p.sub, fontSize: 11.5),
                          ),
                      ],
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onAction,
                      child: Text(actionLabel, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                  if (uc.status != UpdateStatus.downloading)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: uc.dismissBanner,
                      icon: Icon(Icons.close_rounded, color: p.sub, size: 18),
                    ),
                ],
              ),
              if (uc.status == UpdateStatus.downloading) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: uc.downloadProgress > 0 ? uc.downloadProgress : null,
                    minHeight: 4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
