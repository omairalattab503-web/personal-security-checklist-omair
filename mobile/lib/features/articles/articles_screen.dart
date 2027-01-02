import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import '../publishing/dynamic_posts_controller.dart';
import '../publishing/publishing_models.dart';
import '../publishing/widgets/post_card.dart';

enum _ArticlesFilter { all, published, offline, saved }

class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({
    super.key,
    required this.controller,
    required this.onOpenArticle,
    this.dynamicPostsController,
    this.onOpenPublishedPost,
    this.onOpenPostsFeed,
    this.embedded = false,
  });

  final AppController controller;
  final void Function(GuideArticle article) onOpenArticle;
  final DynamicPostsController? dynamicPostsController;
  final void Function(PublishedPost post)? onOpenPublishedPost;
  final VoidCallback? onOpenPostsFeed;
  final bool embedded;

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  _ArticlesFilter _filter = _ArticlesFilter.all;

  static const _articleGradients = [
    [Color(0xFF8B5CF6), Color(0xFFD946EF)],
    [Color(0xFFF59E0B), Color(0xFFFB7185)],
    [Color(0xFF0EA5E9), Color(0xFF2DD4BF)],
    [Color(0xFFEC4899), Color(0xFFF97316)],
    [Color(0xFF10B981), Color(0xFF38BDF8)],
  ];

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final c = widget.controller;
    final s = c.strings;
    final pc = widget.dynamicPostsController;

    Widget buildContent() {
      final dynamicArticles = (pc != null && widget.onOpenPublishedPost != null)
          ? pc.publishedArticles
          : const <PublishedPost>[];
      final localGuides = _filter == _ArticlesFilter.saved
          ? c.bookmarkedArticles
          : (_filter == _ArticlesFilter.published
              ? const <GuideArticle>[]
              : c.bundle.articles);
      final visibleDynamic = _filter == _ArticlesFilter.offline
          ? const <PublishedPost>[]
          : (_filter == _ArticlesFilter.saved
              ? dynamicArticles
                  .where((post) => pc?.isBookmarked(post.id) == true)
                  .toList(growable: false)
              : dynamicArticles);
      final totalSavedCount = c.bookmarkedArticles.length +
          dynamicArticles
              .where((post) => pc?.isBookmarked(post.id) == true)
              .length;
      final showDynamicSection =
          pc != null && widget.onOpenPublishedPost != null && dynamicArticles.isNotEmpty;

      return ListView(
        padding: EdgeInsets.fromLTRB(16, widget.embedded ? 8 : 14, 16, 112),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.articlesSubtitle,
                  style: TextStyle(color: p.sub, fontSize: 14),
                ),
              ),
              if (pc != null && widget.onOpenPostsFeed != null && pc.allLoadedPosts.isNotEmpty)
                TextButton(
                  onPressed: widget.onOpenPostsFeed,
                  child: Text(
                    s.pubExploreFullFeed,
                    style: TextStyle(
                      color: p.gold,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('${s.filterAll} (${c.bundle.articles.length + dynamicArticles.length})'),
                  selected: _filter == _ArticlesFilter.all,
                  onSelected: (_) => setState(() => _filter = _ArticlesFilter.all),
                ),
                if (showDynamicSection) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('${s.pubFilterPublished} (${dynamicArticles.length})'),
                    selected: _filter == _ArticlesFilter.published,
                    onSelected: (_) => setState(() => _filter = _ArticlesFilter.published),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('${s.pubFilterOfflineGuides} (${c.bundle.articles.length})'),
                    selected: _filter == _ArticlesFilter.offline,
                    onSelected: (_) => setState(() => _filter = _ArticlesFilter.offline),
                  ),
                ],
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('${s.savedOnly} ($totalSavedCount)'),
                  selected: _filter == _ArticlesFilter.saved,
                  onSelected: (_) => setState(() => _filter = _ArticlesFilter.saved),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (visibleDynamic.isEmpty && localGuides.isEmpty)
            NexaryxEmptyState(
              icon: Icons.bookmark_border_rounded,
              title: s.noSavedArticles,
            )
          else ...[
            if (visibleDynamic.isNotEmpty) ...[
              Text(
                s.pubDynamicArticlesSection,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final post in visibleDynamic) ...[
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
            ],
            if (localGuides.isNotEmpty) ...[
              if (visibleDynamic.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  s.pubOfflineGuidesSection,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
              ],
              for (var i = 0; i < localGuides.length; i++) ...[
                StaggeredEntrance(
                  index: i,
                  child: _ArticleCard(
                    article: localGuides[i],
                    colors: _articleGradients[i % _articleGradients.length],
                    isAr: c.isAr,
                    bookmarked: c.isArticleBookmarked(localGuides[i].slug),
                    warningLabel: s.warningLabel,
                    summaryLabel: s.arabicSummaryNote,
                    onTap: () => widget.onOpenArticle(localGuides[i]),
                    onToggleBookmark: () => c.toggleArticleBookmark(localGuides[i].slug),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ],
      );
    }

    final body = pc != null
        ? ListenableBuilder(
            listenable: pc,
            builder: (_, __) => buildContent(),
          )
        : buildContent();

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: Text(s.articlesTitle)),
      body: body,
    );
  }
}

class _ArticleCard extends StatelessWidget {
  const _ArticleCard({
    required this.article,
    required this.colors,
    required this.isAr,
    required this.bookmarked,
    required this.warningLabel,
    required this.summaryLabel,
    required this.onTap,
    required this.onToggleBookmark,
  });

  final GuideArticle article;
  final List<Color> colors;
  final bool isAr;
  final bool bookmarked;
  final String warningLabel;
  final String summaryLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final copy = article.copy(isAr);

    return ScaleTap(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GradientMedallion(
                    icon: Icons.menu_book_rounded,
                    colors: colors,
                    size: 44,
                    iconSize: 21,
                  ),
                  const Spacer(),
                  BookmarkBounceButton(
                    saved: bookmarked,
                    onToggle: onToggleBookmark,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(copy.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17)),
              const SizedBox(height: 6),
              Text(
                copy.description,
                style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.5),
              ),
              if (copy.warning.isNotEmpty || (isAr && article.summary)) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (isAr && article.summary)
                      _MetaPill(label: summaryLabel, color: colors.first),
                    if (copy.warning.isNotEmpty)
                      _MetaPill(label: warningLabel, color: p.optional, icon: Icons.warning_amber_rounded),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
