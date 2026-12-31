import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import '../articles/article_detail_screen.dart';
import '../articles/articles_screen.dart';
import '../checklists/checklists_screen.dart';
import '../checklists/section_detail_screen.dart';
import '../home/home_screen.dart';
import '../settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tabIndex = 0;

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

  /// Resolves website-style internal routes such as `/checklist/email/` or `/article/short-list/`.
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
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        return Scaffold(
          body: IndexedStack(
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
                onOpenSection: _openSection,
                onOpenArticle: _openArticle,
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
