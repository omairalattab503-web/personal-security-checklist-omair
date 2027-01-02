import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../data/models/story_models.dart';
import '../../state/app_controller.dart';
import '../publishing/dynamic_posts_controller.dart';
import '../publishing/publishing_models.dart';
import '../publishing/widgets/post_card.dart';

/// Shared helper to display factual incident status badges consistently.
class StoryStatusBadges extends StatelessWidget {
  const StoryStatusBadges({
    super.key,
    required this.story,
    required this.strings,
  });

  final CyberStory story;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final (label, color, icon) = switch (story.status) {
      IncidentStatus.confirmedBreach => (
          strings.storyStatusBreach,
          p.advanced,
          Icons.gpp_bad_rounded,
        ),
      IncidentStatus.financialFraud => (
          strings.storyStatusFraud,
          p.optional,
          Icons.account_balance_wallet_rounded,
        ),
      IncidentStatus.thwartedAttempt => (
          strings.storyStatusThwarted,
          p.essential,
          Icons.verified_user_rounded,
        ),
    };

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _BadgePill(label: label, color: color, icon: icon),
        if (story.isAiPowered)
          _BadgePill(
            label: strings.storyAiBadge,
            color: p.info,
            icon: Icons.auto_awesome_rounded,
          ),
      ],
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable 4:3 story cover art widget with graceful fallback.
class StoryCoverImage extends StatelessWidget {
  const StoryCoverImage({
    super.key,
    required this.assetPath,
    this.borderRadius = 18,
  });

  final String assetPath;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    final decodeW = (MediaQuery.sizeOf(context).width * dpr).round().clamp(360, 960);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          cacheWidth: decodeW,
          errorBuilder: (_, __, ___) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: p.brandGradient,
              ),
            ),
            child: const Center(
              child: Icon(Icons.shield_rounded, color: Colors.white, size: 42),
            ),
          ),
        ),
      ),
    );
  }
}

enum _StoryFilter { all, socialEngineering, aiDeepfakes, securityBreaches, saved }

/// Premium library of real-world cybersecurity incidents & awareness stories.
class StoriesScreen extends StatefulWidget {
  const StoriesScreen({
    super.key,
    required this.controller,
    required this.onOpenStory,
    this.dynamicPostsController,
    this.onOpenPublishedPost,
    this.embedded = false,
  });

  final AppController controller;
  final void Function(CyberStory story) onOpenStory;
  final DynamicPostsController? dynamicPostsController;
  final void Function(PublishedPost post)? onOpenPublishedPost;
  final bool embedded;

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _StoryFilter _filter = _StoryFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  StoryCategory? get _selectedCategory => switch (_filter) {
        _StoryFilter.socialEngineering => StoryCategory.socialEngineering,
        _StoryFilter.aiDeepfakes => StoryCategory.aiDeepfakes,
        _StoryFilter.securityBreaches => StoryCategory.securityBreaches,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final c = widget.controller;
    final s = c.strings;

    final pc = widget.dynamicPostsController;

    Widget buildBody() {
      final filtered = c.searchStories(
        _query,
        category: _selectedCategory,
        savedOnly: _filter == _StoryFilter.saved,
      );
      final showFeatured =
          _filter == _StoryFilter.all && _query.trim().isEmpty && filtered.isNotEmpty;
      final featured = showFeatured ? filtered.first : null;
      final listItems = showFeatured ? filtered.skip(1).toList(growable: false) : filtered;
      final dynamicStories = (pc != null &&
              widget.onOpenPublishedPost != null &&
              _selectedCategory == null &&
              _query.trim().isEmpty)
          ? pc
              .publishedStories(c.stories.map((st) => st.id))
              .where((post) =>
                  _filter != _StoryFilter.saved || pc.isBookmarked(post.id))
              .toList(growable: false)
          : const <PublishedPost>[];

      return ListView(
      padding: EdgeInsets.fromLTRB(16, widget.embedded ? 8 : 14, 16, 112),
      children: [
          // Introductory Gradient Banner
          StaggeredEntrance(
            index: 0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.stroke),
              ),
              child: AuroraBackdrop(
                borderRadius: 24,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GradientMedallion(
                            icon: Icons.auto_stories_rounded,
                            colors: p.brandGradient,
                            size: 42,
                            iconSize: 21,
                            radius: 13,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.storiesSectionTitle,
                                  style: TextStyle(
                                    fontFamily: NexaryxTheme.displayFontOf(context),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: p.text,
                                  ),
                                ),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    s.storiesSectionSubtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.englishFont,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.gold,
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
                        s.storiesSectionIntro,
                        style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.6),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: p.panel.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.line),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.menu_book_rounded, size: 14, color: p.gold),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                s.storiesProgressLabel(c.readStoriesCount, c.stories.length),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Search Box
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: s.storiesSearchHint,
              prefixIcon: Icon(Icons.search_rounded, color: p.gold),
              suffixIcon: _query.trim().isNotEmpty
                  ? IconButton(
                      tooltip: s.clearSearch,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: Icon(Icons.close_rounded, color: p.sub),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),

          // Category & Saved Filter Chips
          SizedBox(
            height: (44 * ts).roundToDouble(),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final (mode, label) in [
                  (_StoryFilter.all, s.filterAll),
                  (_StoryFilter.socialEngineering, s.storiesCategorySocial),
                  (_StoryFilter.aiDeepfakes, s.storiesCategoryAi),
                  (_StoryFilter.securityBreaches, s.storiesCategoryBreaches),
                  (_StoryFilter.saved, s.filterSaved),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _filter == mode,
                      onSelected: (_) => setState(() => _filter = mode),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (dynamicStories.isNotEmpty) ...[
            Text(
              s.pubNewStoriesSection,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            for (final post in dynamicStories) ...[
              PublishedPostCard(
                post: post,
                isAr: c.isAr,
                strings: s,
                categoryLabel: pc?.categoryById(post.categoryId)?.name(c.isAr),
                bookmarked: pc?.isBookmarked(post.id) == true,
                onTap: () => widget.onOpenPublishedPost!(post),
                onToggleBookmark: () => pc?.toggleBookmark(post.id),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 6),
            Text(
              s.pubCuratedStoriesSection,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
          ],

          if (filtered.isEmpty && dynamicStories.isEmpty)
            NexaryxEmptyState(
              icon: Icons.auto_stories_outlined,
              title: s.storyNoResults,
              actionLabel: s.resetFilters,
              onAction: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _filter = _StoryFilter.all;
                });
              },
            )
          else ...[
            // Featured Story Card
            if (featured != null) ...[
              _StoryCard(
                story: featured,
                controller: c,
                featured: true,
                onTap: () => widget.onOpenStory(featured),
              ),
              const SizedBox(height: 14),
            ],

            // Remaining Story Cards
            for (final story in listItems) ...[
              _StoryCard(
                story: story,
                controller: c,
                featured: false,
                onTap: () => widget.onOpenStory(story),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      );
    }

    final body = pc != null
        ? ListenableBuilder(listenable: pc, builder: (_, __) => buildBody())
        : buildBody();

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: Text(s.storiesSectionTitle)),
      body: body,
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.story,
    required this.controller,
    required this.featured,
    required this.onTap,
  });

  final CyberStory story;
  final AppController controller;
  final bool featured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final isAr = controller.isAr;
    final read = controller.isStoryRead(story.id);
    final saved = controller.isStoryBookmarked(story.id);

    return ScaleTap(
      onTap: onTap,
      scale: 0.98,
      child: NexaryxCard(
        padding: EdgeInsets.zero,
        borderColor: featured ? p.gold.withValues(alpha: 0.45) : p.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                StoryCoverImage(
                  assetPath: story.imageAsset,
                  borderRadius: 21,
                ),
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (featured) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: p.brandGradient),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            s.storiesFeaturedLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          story.incidentDate,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: 6,
                  end: 6,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      shape: BoxShape.circle,
                    ),
                    child: BookmarkBounceButton(
                      saved: saved,
                      size: 20,
                      tooltip: saved ? s.bookmarked : s.bookmark,
                      onToggle: () => controller.toggleStoryBookmark(story.id),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StoryStatusBadges(story: story, strings: s),
                  const SizedBox(height: 9),
                  Text(
                    story.title(isAr),
                    style: TextStyle(
                      fontFamily: NexaryxTheme.displayFontOf(context),
                      fontSize: featured ? 17.5 : 15.5,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    story.summary(isAr),
                    maxLines: featured ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: read ? p.essential : p.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            read ? s.storiesReadBadge : s.storiesUnreadBadge,
                            style: TextStyle(
                              color: read ? p.essential : p.gold,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        story.categoryLabel(isAr),
                        style: TextStyle(
                          color: p.deepPurple,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        s.readingTimeMin(story.readingMinutes),
                        style: TextStyle(color: p.sub, fontSize: 11.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
