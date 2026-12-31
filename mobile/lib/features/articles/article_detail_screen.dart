import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/nexaryx_markdown.dart';
import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';

class ArticleDetailScreen extends StatelessWidget {
  const ArticleDetailScreen({
    super.key,
    required this.controller,
    required this.article,
    required this.onInternalRoute,
  });

  final AppController controller;
  final GuideArticle article;
  final void Function(String route) onInternalRoute;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.strings;
        final isAr = controller.isAr;
        final copy = article.copy(isAr);
        final bookmarked = controller.isArticleBookmarked(article.slug);

        void notifyFailed() {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.openLinkFailed)),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(copy.title, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: bookmarked ? s.bookmarked : s.bookmark,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  controller.toggleArticleBookmark(article.slug);
                },
                icon: Icon(
                  bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: bookmarked ? p.gold : p.sub,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              if (copy.warning.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.optional.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.optional.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: p.optional, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${s.warningLabel}: ',
                                style: TextStyle(color: p.optional, fontWeight: FontWeight.w700),
                              ),
                              TextSpan(text: copy.warning, style: TextStyle(color: p.text)),
                            ],
                          ),
                          style: const TextStyle(fontSize: 13.5, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: p.gold),
                      ),
                      if (isAr && article.summary) ...[
                        const SizedBox(height: 6),
                        Text(
                          s.arabicSummaryNote,
                          style: TextStyle(color: p.sub, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 14),
                      NexaryxMarkdown(
                        data: copy.body,
                        fontSize: 15,
                        onInternalRoute: onInternalRoute,
                        onExternalFailed: notifyFailed,
                      ),
                    ],
                  ),
                ),
              ),
              if (isAr && article.summary && article.en.body.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      title: Text(
                        s.fullEnglishArticle,
                        style: TextStyle(color: p.gold, fontWeight: FontWeight.w700, fontSize: 14.5),
                      ),
                      children: [
                        NexaryxMarkdown(
                          data: article.en.body,
                          textDirection: TextDirection.ltr,
                          fontSize: 14,
                          onInternalRoute: onInternalRoute,
                          onExternalFailed: notifyFailed,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
