import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/nexaryx_colors.dart';
import '../../../core/theme/nexaryx_theme.dart';
import '../../../core/widgets/animated_ui.dart';
import '../../../core/widgets/design_system.dart';
import '../cloudinary_media_service.dart';
import '../dynamic_posts_controller.dart';
import '../publishing_models.dart';
import 'cloudinary_media_widgets.dart';

/// Compact horizontal Home section displaying the latest published dynamic posts.
///
/// Renders `SizedBox.shrink()` when dynamic publishing is disabled or no posts
/// are loaded, keeping Guest/offline Home 100% clean with zero clutter.
class HomeLatestPostsSection extends StatelessWidget {
  const HomeLatestPostsSection({
    super.key,
    required this.controller,
    required this.isAr,
    required this.strings,
    required this.onOpenPost,
    required this.onOpenFeed,
  });

  final DynamicPostsController controller;
  final bool isAr;
  final AppStrings strings;
  final void Function(PublishedPost post) onOpenPost;
  final VoidCallback onOpenFeed;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final posts = controller.latestForHome(limit: 6);
        if (posts.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.dynamic_feed_rounded, size: 19, color: p.gold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    strings.pubHomeSectionTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: onOpenFeed,
                  child: Text(
                    strings.pubHomeViewAll,
                    style: TextStyle(
                      color: p.gold,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: (264 * ts).roundToDouble(),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: posts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final post = posts[index];
                  final cat = controller.categoryById(post.categoryId);
                  final hasCover = post.coverUrls?.hasAnyValidUrl == true;
                  final bookmarked = controller.isBookmarked(post.id);

                  return SizedBox(
                    width: 246,
                    child: ScaleTap(
                      onTap: () => onOpenPost(post),
                      scale: 0.975,
                      child: NexaryxCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (hasCover)
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(21),
                                ),
                                child: CyberelleNetworkImage(
                                  url: CloudinaryUrlPolicy.selectCoverUrl(
                                    logicalWidth: 246,
                                    devicePixelRatio:
                                        MediaQuery.devicePixelRatioOf(context),
                                    thumb400: post.coverUrls!.thumb400,
                                    card800: post.coverUrls!.card800,
                                    hero1200: post.coverUrls!.hero1200,
                                  ),
                                  semanticLabel: post.coverAlt(isAr),
                                  aspectRatio: 16 / 7.2,
                                  borderRadius: 0,
                                  maxDecodeWidth: 800,
                                  unavailableLabel: strings.pubMediaUnavailable,
                                ),
                              )
                            else
                              Container(
                                height: 74,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(21),
                                  ),
                                  gradient: LinearGradient(
                                    colors: p.softGradient,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    post.contentType ==
                                            PublishedContentType.securityAlert
                                        ? Icons.notifications_active_rounded
                                        : post.contentType ==
                                                PublishedContentType.story
                                            ? Icons.auto_stories_rounded
                                            : Icons.article_rounded,
                                    color: p.gold,
                                    size: 28,
                                  ),
                                ),
                              ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(11),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            cat?.name(isAr) ??
                                                strings.pubPublishedBadge,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily:
                                                  NexaryxTheme.labelFontOf(
                                                context,
                                              ),
                                              color: p.gold,
                                              fontSize: 10.8,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        BookmarkBounceButton(
                                          saved: bookmarked,
                                          size: 17,
                                          onToggle: () => controller
                                              .toggleBookmark(post.id),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Expanded(
                                      child: Text(
                                        post.title(isAr),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily:
                                              NexaryxTheme.displayFontOf(context),
                                          fontSize: 13.2,
                                          fontWeight: FontWeight.w800,
                                          color: p.text,
                                          height: 1.32,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      strings.readingTimeMin(post.readingTimeMin),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.sub,
                                        fontSize: 10.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
