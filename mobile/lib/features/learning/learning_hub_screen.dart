import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../data/models/bundle_models.dart';
import '../../data/models/story_models.dart';
import '../../state/app_controller.dart';
import '../articles/articles_screen.dart';
import '../checklists/checklists_screen.dart';
import '../stories/stories_screen.dart';

/// Unified **TAB 02 — تعلّمي (Learning)** hub.
///
/// Hosts all three existing educational collections inside an [IndexedStack]
/// so search queries, filters, and scroll states are preserved when switching:
/// - `0`: Awareness Library (258 lessons & 12 categories)
/// - `1`: Real-World Cybersecurity Stories (9 incidents & quizzes)
/// - `2`: Practical Guides (5 guides)
class LearningHubScreen extends StatefulWidget {
  const LearningHubScreen({
    super.key,
    required this.controller,
    this.subTabController,
    required this.onOpenSection,
    this.onOpenLesson,
    required this.onOpenStory,
    required this.onOpenArticle,
  });

  final AppController controller;
  final ValueNotifier<int>? subTabController;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final void Function(CyberStory story) onOpenStory;
  final void Function(GuideArticle article) onOpenArticle;

  @override
  State<LearningHubScreen> createState() => _LearningHubScreenState();
}

class _LearningHubScreenState extends State<LearningHubScreen> {
  late int _activeSubTab;

  @override
  void initState() {
    super.initState();
    _activeSubTab = (widget.subTabController?.value ?? 0).clamp(0, 2);
    widget.subTabController?.addListener(_onExternalSubTabChanged);
  }

  @override
  void didUpdateWidget(covariant LearningHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabController != widget.subTabController) {
      oldWidget.subTabController?.removeListener(_onExternalSubTabChanged);
      widget.subTabController?.addListener(_onExternalSubTabChanged);
      _activeSubTab = (widget.subTabController?.value ?? _activeSubTab).clamp(0, 2);
    }
  }

  @override
  void dispose() {
    widget.subTabController?.removeListener(_onExternalSubTabChanged);
    super.dispose();
  }

  void _onExternalSubTabChanged() {
    final next = (widget.subTabController?.value ?? 0).clamp(0, 2);
    if (next != _activeSubTab && mounted) {
      setState(() => _activeSubTab = next);
    }
  }

  void _selectSubTab(int index) {
    if (_activeSubTab == index) return;
    setState(() => _activeSubTab = index);
    if (widget.subTabController != null && widget.subTabController!.value != index) {
      widget.subTabController!.value = index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;

    final tabs = [
      (Icons.auto_awesome_mosaic_rounded, s.tabChecklists, c.bundle.totalItems),
      (Icons.auto_stories_rounded, s.tabStories, c.stories.length),
      (Icons.menu_book_rounded, s.tabArticles, c.bundle.articles.length),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tabLearning),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _selectSubTab(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: _activeSubTab == i ? p.tint : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: _activeSubTab == i
                                ? Border.all(color: p.stroke)
                                : null,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tabs[i].$1,
                                    size: 15,
                                    color: _activeSubTab == i ? p.gold : p.sub,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${tabs[i].$2} (${tabs[i].$3})',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.labelFontOf(context),
                                      fontSize: 12,
                                      fontWeight: _activeSubTab == i
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: _activeSubTab == i ? p.gold : p.sub,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _activeSubTab,
        children: [
          ChecklistsScreen(
            controller: c,
            onOpenSection: widget.onOpenSection,
            onOpenLesson: widget.onOpenLesson,
            embedded: true,
          ),
          StoriesScreen(
            controller: c,
            onOpenStory: widget.onOpenStory,
            embedded: true,
          ),
          ArticlesScreen(
            controller: c,
            onOpenArticle: widget.onOpenArticle,
            embedded: true,
          ),
        ],
      ),
    );
  }
}
