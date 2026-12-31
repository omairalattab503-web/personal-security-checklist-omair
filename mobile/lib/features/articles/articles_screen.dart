import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({
    super.key,
    required this.controller,
    required this.onOpenArticle,
    this.embedded = false,
  });

  final AppController controller;
  final void Function(GuideArticle article) onOpenArticle;
  final bool embedded;

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  bool _savedOnly = false;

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
    final articles = _savedOnly ? c.bookmarkedArticles : c.bundle.articles;

    final body = ListView(
      padding: EdgeInsets.fromLTRB(16, widget.embedded ? 8 : 14, 16, 112),
      children: [
          Text(s.articlesSubtitle, style: TextStyle(color: p.sub, fontSize: 14)),
          const SizedBox(height: 12),
          Row(
            children: [
              ChoiceChip(
                label: Text('${s.filterAll} (${c.bundle.articles.length})'),
                selected: !_savedOnly,
                onSelected: (_) => setState(() => _savedOnly = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('${s.savedOnly} (${c.bookmarkedArticles.length})'),
                selected: _savedOnly,
                onSelected: (_) => setState(() => _savedOnly = true),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (articles.isEmpty)
            NexaryxEmptyState(
              icon: Icons.bookmark_border_rounded,
              title: s.noSavedArticles,
            )
          else
            for (var i = 0; i < articles.length; i++) ...[
              StaggeredEntrance(
                index: i,
                child: _ArticleCard(
                  article: articles[i],
                  colors: _articleGradients[i % _articleGradients.length],
                  isAr: c.isAr,
                  bookmarked: c.isArticleBookmarked(articles[i].slug),
                  warningLabel: s.warningLabel,
                  summaryLabel: s.arabicSummaryNote,
                  onTap: () => widget.onOpenArticle(articles[i]),
                  onToggleBookmark: () => c.toggleArticleBookmark(articles[i].slug),
              ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      );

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
