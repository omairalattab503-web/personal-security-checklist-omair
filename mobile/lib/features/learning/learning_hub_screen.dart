import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../data/models/bundle_models.dart';
import '../../data/models/story_models.dart';
import '../../state/app_controller.dart';
import '../articles/articles_screen.dart';
import '../checklists/checklists_screen.dart';
import '../gamification/gamification_controller.dart';
import '../gamification/learning_journey_view.dart';
import '../publishing/dynamic_posts_controller.dart';
import '../publishing/publishing_models.dart';
import '../stories/stories_screen.dart';

/// Unified **TAB 02 — تعلّمي (Learning)** hub.
///
/// Hosts all four learning collections inside an [IndexedStack]
/// so search queries, filters, and scroll states are preserved when switching:
/// - `0`: Awareness Library (258 lessons & 12 categories)
/// - `1`: Learning Journey (6 structured pathways)
/// - `2`: Real-World Cybersecurity Stories (9 incidents & quizzes)
/// - `3`: Practical Guides (5 guides)
class LearningHubScreen extends StatefulWidget {
  const LearningHubScreen({
    super.key,
    required this.controller,
    this.gamificationController,
    this.onOpenDailyChallenge,
    this.subTabController,
    required this.onOpenSection,
    this.onOpenLesson,
    required this.onOpenStory,
    required this.onOpenArticle,
    this.dynamicPostsController,
    this.onOpenPublishedPost,
    this.onOpenPostsFeed,
  });

  final AppController controller;
  final GamificationController? gamificationController;
  final VoidCallback? onOpenDailyChallenge;
  final ValueNotifier<int>? subTabController;
  final void Function(SecuritySection section, {String? highlightItemId}) onOpenSection;
  final void Function(SecuritySection section, ChecklistItem item)? onOpenLesson;
  final void Function(CyberStory story) onOpenStory;
  final void Function(GuideArticle article) onOpenArticle;
  final DynamicPostsController? dynamicPostsController;
  final void Function(PublishedPost post)? onOpenPublishedPost;
  final VoidCallback? onOpenPostsFeed;

  @override
  State<LearningHubScreen> createState() => _LearningHubScreenState();
}

class _LearningHubScreenState extends State<LearningHubScreen> {
  late int _activeSubTab;

  int get _maxTabIndex => widget.gamificationController != null ? 3 : 2;

  @override
  void initState() {
    super.initState();
    _activeSubTab = (widget.subTabController?.value ?? 0).clamp(0, _maxTabIndex);
    widget.subTabController?.addListener(_onExternalSubTabChanged);
  }

  @override
  void didUpdateWidget(covariant LearningHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabController != widget.subTabController) {
      oldWidget.subTabController?.removeListener(_onExternalSubTabChanged);
      widget.subTabController?.addListener(_onExternalSubTabChanged);
      _activeSubTab = (widget.subTabController?.value ?? _activeSubTab).clamp(0, _maxTabIndex);
    }
  }

  @override
  void dispose() {
    widget.subTabController?.removeListener(_onExternalSubTabChanged);
    super.dispose();
  }

  void _onExternalSubTabChanged() {
    final next = (widget.subTabController?.value ?? 0).clamp(0, _maxTabIndex);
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
    final gc = widget.gamificationController;
    final s = c.strings;

    final tabs = [
      (Icons.auto_awesome_mosaic_rounded, s.tabChecklists, c.bundle.totalItems),
      if (gc != null) (Icons.route_rounded, s.tabJourney, gc.learningProgress.pathways.length),
      (Icons.auto_stories_rounded, s.tabStories, c.stories.length),
      (Icons.menu_book_rounded, s.tabArticles, c.bundle.articles.length),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tabLearning),
        actions: [
          if (widget.onOpenDailyChallenge != null)
            IconButton(
              tooltip: s.dailyChallengeTitle,
              onPressed: widget.onOpenDailyChallenge,
              icon: Icon(Icons.bolt_rounded, color: p.gold),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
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
                          padding: const EdgeInsets.symmetric(horizontal: 3),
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
                                    size: 14,
                                    color: _activeSubTab == i ? p.gold : p.sub,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${tabs[i].$2} (${tabs[i].$3})',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.labelFontOf(context),
                                      fontSize: 11.5,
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
        index: _activeSubTab.clamp(0, tabs.length - 1),
        children: [
          ChecklistsScreen(
            controller: c,
            onOpenSection: widget.onOpenSection,
            onOpenLesson: widget.onOpenLesson,
            embedded: true,
          ),
          if (gc != null)
            LearningJourneyView(
              appController: c,
              gamificationController: gc,
              onOpenLesson: (section, item) {
                if (widget.onOpenLesson != null) {
                  widget.onOpenLesson!(section, item);
                } else {
                  widget.onOpenSection(section, highlightItemId: item.id);
                }
              },
              onOpenDailyChallenge: widget.onOpenDailyChallenge ?? () {},
            ),
          StoriesScreen(
            controller: c,
            onOpenStory: widget.onOpenStory,
            dynamicPostsController: widget.dynamicPostsController,
            onOpenPublishedPost: widget.onOpenPublishedPost,
            embedded: true,
          ),
          ArticlesScreen(
            controller: c,
            onOpenArticle: widget.onOpenArticle,
            dynamicPostsController: widget.dynamicPostsController,
            onOpenPublishedPost: widget.onOpenPublishedPost,
            onOpenPostsFeed: widget.onOpenPostsFeed,
            embedded: true,
          ),
        ],
      ),
    );
  }
}
