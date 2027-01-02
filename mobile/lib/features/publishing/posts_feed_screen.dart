import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/design_system.dart';
import 'dynamic_posts_controller.dart';
import 'publishing_models.dart';
import 'widgets/post_card.dart';

/// Paginated, theme-adaptive feed for dynamically published CYBERELLE articles,
/// stories, and security alerts.
class PostsFeedScreen extends StatefulWidget {
  const PostsFeedScreen({
    super.key,
    required this.controller,
    required this.isAr,
    required this.strings,
    required this.onOpenPost,
    this.initialCategoryId,
    this.initialTagId,
    this.initialContentType,
    this.embedded = false,
  });

  final DynamicPostsController controller;
  final bool isAr;
  final AppStrings strings;
  final void Function(PublishedPost post) onOpenPost;
  final String? initialCategoryId;
  final String? initialTagId;
  final PublishedContentType? initialContentType;
  final bool embedded;

  @override
  State<PostsFeedScreen> createState() => _PostsFeedScreenState();
}

class _PostsFeedScreenState extends State<PostsFeedScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.controller.searchQuery;
    if (widget.initialCategoryId != null ||
        widget.initialTagId != null ||
        widget.initialContentType != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.applyFilters(
          categoryId: widget.initialCategoryId,
          tagId: widget.initialTagId,
          contentType: widget.initialContentType,
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _errorMessage(PublishingFailure? failure) {
    return switch (failure) {
      PublishingFailure.permissionDenied => widget.strings.pubErrorPermission,
      PublishingFailure.sessionExpired => widget.strings.pubErrorSessionExpired,
      PublishingFailure.offline => widget.strings.pubOfflineBanner,
      _ => widget.strings.pubErrorGeneric,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
    final c = widget.controller;
    final s = widget.strings;
    final isAr = widget.isAr;

    final body = ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final posts = c.filteredPosts;
        final bannerText = c.settings.banner(isAr);
        final isInitialLoading =
            c.status == PostsLoadStatus.loading && posts.isEmpty;
        final showFeatured = posts.isNotEmpty &&
            c.searchQuery.trim().isEmpty &&
            c.selectedCategoryId == null &&
            c.selectedTagId == null &&
            c.selectedContentType == null &&
            !c.savedOnly &&
            posts.first.featured;

        return RefreshIndicator(
          color: p.gold,
          onRefresh: c.refresh,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              widget.embedded ? 8 : 14,
              16,
              widget.embedded ? 112 : 36,
            ),
            children: [
              Text(
                s.pubFeedSubtitle,
                style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.5),
              ),
              const SizedBox(height: 12),

              if (bannerText != null) ...[
                _InfoBanner(
                  icon: Icons.campaign_outlined,
                  text: bannerText,
                  color: p.info,
                ),
                const SizedBox(height: 10),
              ],

              if (c.isOfflineFallback ||
                  c.status == PostsLoadStatus.offline) ...[
                _InfoBanner(
                  icon: Icons.wifi_off_rounded,
                  text: posts.isEmpty ? s.pubOfflineEmptyBanner : s.pubOfflineBanner,
                  color: p.optional,
                  actionLabel: s.pubRetry,
                  onAction: c.refresh,
                ),
                const SizedBox(height: 10),
              ],

              // Search field (debounced inside controller)
              TextField(
                controller: _searchController,
                onChanged: c.setSearchQuery,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.pubSearchHint,
                  prefixIcon: Icon(Icons.search_rounded, color: p.gold),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: s.clearSearch,
                          onPressed: () {
                            _searchController.clear();
                            c.setSearchQuery('', immediate: true);
                          },
                          icon: Icon(Icons.close_rounded, color: p.sub),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),

              // Content-type & saved chips
              SizedBox(
                height: (42 * ts).roundToDouble(),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(s.pubFilterAll),
                        selected:
                            c.selectedContentType == null && !c.savedOnly,
                        onSelected: (_) => c.applyFilters(
                          clearContentType: true,
                          savedOnly: false,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(s.pubFilterArticles),
                        selected: c.selectedContentType ==
                                PublishedContentType.article &&
                            !c.savedOnly,
                        onSelected: (_) => c.applyFilters(
                          contentType: PublishedContentType.article,
                          savedOnly: false,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(s.pubFilterStories),
                        selected: c.selectedContentType ==
                                PublishedContentType.story &&
                            !c.savedOnly,
                        onSelected: (_) => c.applyFilters(
                          contentType: PublishedContentType.story,
                          savedOnly: false,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(s.pubFilterAlerts),
                        selected: c.selectedContentType ==
                                PublishedContentType.securityAlert &&
                            !c.savedOnly,
                        onSelected: (_) => c.applyFilters(
                          contentType: PublishedContentType.securityAlert,
                          savedOnly: false,
                        ),
                      ),
                    ),
                    ChoiceChip(
                      label: Text(
                        '${s.pubFilterSaved} (${c.bookmarkedPostIds.length})',
                      ),
                      selected: c.savedOnly,
                      onSelected: (_) => c.applyFilters(
                        savedOnly: !c.savedOnly,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Category chips
              SizedBox(
                height: (40 * ts).roundToDouble(),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: c.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (context, idx) {
                    final cat = c.categories[idx];
                    final selected = c.selectedCategoryId == cat.id;
                    return FilterChip(
                      label: Text(cat.name(isAr)),
                      selected: selected,
                      onSelected: (_) => c.applyFilters(
                        categoryId: selected ? null : cat.id,
                        clearCategory: selected,
                      ),
                    );
                  },
                ),
              ),

              if (c.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: (38 * ts).roundToDouble(),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: c.tags.length.clamp(0, 12),
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final tag = c.tags[idx];
                      final selected = c.selectedTagId == tag.id;
                      return FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('#${tag.name(isAr)}'),
                        selected: selected,
                        onSelected: (_) => c.applyFilters(
                          tagId: selected ? null : tag.id,
                          clearTag: selected,
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 14),

              if (!c.settings.publishingEnabled)
                NexaryxEmptyState(
                  icon: Icons.pause_circle_outline_rounded,
                  title: s.pubDisabledTitle,
                  subtitle: bannerText ?? s.pubEmptySubtitle,
                )
              else if (isInitialLoading) ...[
                const PostCardSkeleton(),
                const SizedBox(height: 12),
                const PostCardSkeleton(),
              ] else if (c.status == PostsLoadStatus.error &&
                  posts.isEmpty) ...[
                NexaryxEmptyState(
                  icon: c.lastError == PublishingFailure.permissionDenied
                      ? Icons.lock_outline_rounded
                      : Icons.cloud_off_rounded,
                  title: _errorMessage(c.lastError),
                  actionLabel: s.pubRetry,
                  onAction: c.refresh,
                ),
              ] else if (posts.isEmpty) ...[
                NexaryxEmptyState(
                  icon: c.savedOnly
                      ? Icons.bookmark_border_rounded
                      : Icons.dynamic_feed_outlined,
                  title: c.savedOnly
                      ? s.pubEmptySavedTitle
                      : (c.searchQuery.trim().isNotEmpty ||
                              c.selectedCategoryId != null ||
                              c.selectedTagId != null ||
                              c.selectedContentType != null)
                          ? s.pubEmptyFilteredTitle
                          : s.pubEmptyTitle,
                  subtitle: s.pubEmptySubtitle,
                  actionLabel: (c.searchQuery.trim().isNotEmpty ||
                          c.selectedCategoryId != null ||
                          c.selectedTagId != null ||
                          c.selectedContentType != null ||
                          c.savedOnly)
                      ? s.pubResetFilters
                      : (c.isAvailable ? s.pubRetry : null),
                  onAction: (c.searchQuery.trim().isNotEmpty ||
                          c.selectedCategoryId != null ||
                          c.selectedTagId != null ||
                          c.selectedContentType != null ||
                          c.savedOnly)
                      ? () {
                          _searchController.clear();
                          c.resetFilters();
                        }
                      : (c.isAvailable ? c.refresh : null),
                ),
              ] else ...[
                for (var i = 0; i < posts.length; i++) ...[
                  PublishedPostCard(
                    post: posts[i],
                    isAr: isAr,
                    strings: s,
                    featured: showFeatured && i == 0,
                    categoryLabel:
                        c.categoryById(posts[i].categoryId)?.name(isAr),
                    bookmarked: c.isBookmarked(posts[i].id),
                    onTap: () => widget.onOpenPost(posts[i]),
                    onToggleBookmark: () => c.toggleBookmark(posts[i].id),
                  ),
                  const SizedBox(height: 12),
                ],
                if (c.hasMore && !c.savedOnly)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: c.status == PostsLoadStatus.loadingMore
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.gold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  s.pubLoadingMore,
                                  style: TextStyle(color: p.sub, fontSize: 13),
                                ),
                              ],
                            )
                          : NexaryxSecondaryButton(
                              label: s.pubLoadMore,
                              icon: Icons.expand_more_rounded,
                              onPressed: c.loadMore,
                            ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(s.pubFeedTitle)),
      body: body,
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.text,
    required this.color,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final Color color;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: p.text, fontSize: 12.5, height: 1.4),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
