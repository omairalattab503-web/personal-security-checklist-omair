import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/nexaryx_colors.dart';
import '../../../core/theme/nexaryx_theme.dart';
import '../../../core/widgets/animated_ui.dart';
import '../../../core/widgets/design_system.dart';
import '../cloudinary_media_service.dart';
import '../publishing_models.dart';
import 'cloudinary_media_widgets.dart';

/// Theme-adaptive card for a published dynamic article, story, or security alert.
class PublishedPostCard extends StatelessWidget {
  const PublishedPostCard({
    super.key,
    required this.post,
    required this.isAr,
    required this.strings,
    required this.bookmarked,
    required this.onTap,
    required this.onToggleBookmark,
    this.categoryLabel,
    this.featured = false,
  });

  final PublishedPost post;
  final bool isAr;
  final AppStrings strings;
  final bool bookmarked;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;
  final String? categoryLabel;
  final bool featured;

  (String, Color, IconData) _typeMeta(NexaryxPalette p) {
    if (post.contentType == PublishedContentType.securityAlert) {
      return switch (post.alertSeverity) {
        PublishedAlertSeverity.critical => (
            strings.pubSeverityCritical,
            p.advanced,
            Icons.gpp_bad_rounded,
          ),
        PublishedAlertSeverity.warning => (
            strings.pubSeverityWarning,
            p.optional,
            Icons.warning_amber_rounded,
          ),
        _ => (
            strings.pubSeverityInfo,
            p.info,
            Icons.notifications_active_outlined,
          ),
      };
    }
    if (post.contentType == PublishedContentType.story) {
      return (
        strings.pubFilterStories,
        p.accentSecondary,
        Icons.auto_stories_rounded,
      );
    }
    return (
      strings.pubFilterArticles,
      p.gold,
      Icons.article_outlined,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final (typeLabel, typeColor, typeIcon) = _typeMeta(p);
    final hasCover = post.coverUrls?.hasAnyValidUrl == true;

    return ScaleTap(
      onTap: onTap,
      scale: 0.985,
      child: NexaryxCard(
        padding: EdgeInsets.zero,
        borderColor: featured
            ? p.gold.withValues(alpha: 0.48)
            : (post.contentType == PublishedContentType.securityAlert &&
                    post.alertSeverity == PublishedAlertSeverity.critical)
                ? p.advanced.withValues(alpha: 0.48)
                : p.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasCover)
              Stack(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final dpr = MediaQuery.devicePixelRatioOf(context);
                      final url = CloudinaryUrlPolicy.selectCoverUrl(
                        logicalWidth: constraints.maxWidth,
                        devicePixelRatio: dpr,
                        thumb400: post.coverUrls!.thumb400,
                        card800: post.coverUrls!.card800,
                        hero1200: post.coverUrls!.hero1200,
                      );
                      return ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(21),
                        ),
                        child: CyberelleNetworkImage(
                          url: url,
                          semanticLabel: post.coverAlt(isAr),
                          aspectRatio: featured ? 16 / 9 : 16 / 8.8,
                          borderRadius: 0,
                          unavailableLabel: strings.pubMediaUnavailable,
                        ),
                      );
                    },
                  ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (featured) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: p.brandGradient),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              strings.pubFeaturedBadge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              post.formattedPublishedDate,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.48),
                        shape: BoxShape.circle,
                      ),
                      child: BookmarkBounceButton(
                        saved: bookmarked,
                        size: 20,
                        tooltip: bookmarked
                            ? strings.bookmarked
                            : strings.bookmark,
                        onToggle: onToggleBookmark,
                      ),
                    ),
                  ),
                  if (post.videoDelivery != null)
                    PositionedDirectional(
                      bottom: 10,
                      end: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.play_circle_outline_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              strings.pubVideoBadge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            if (!hasCover)
              Container(
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(21),
                  ),
                  gradient: LinearGradient(
                    colors: post.contentType == PublishedContentType.securityAlert
                        ? [typeColor, p.gold]
                        : p.brandGradient,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            _PostBadge(
                              label: typeLabel,
                              color: typeColor,
                              icon: typeIcon,
                            ),
                            if (categoryLabel != null &&
                                categoryLabel!.isNotEmpty)
                              _PostBadge(
                                label: categoryLabel!,
                                color: p.deepPurple,
                              ),
                          ],
                        ),
                      ),
                      if (!hasCover) ...[
                        const SizedBox(width: 6),
                        BookmarkBounceButton(
                          saved: bookmarked,
                          size: 20,
                          tooltip: bookmarked
                              ? strings.bookmarked
                              : strings.bookmark,
                          onToggle: onToggleBookmark,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    post.title(isAr),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: NexaryxTheme.displayFontOf(context),
                      fontSize: featured ? 17.5 : 15.5,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                      height: 1.36,
                    ),
                  ),
                  if (post.summary(isAr).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      post.summary(isAr),
                      maxLines: featured ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded, size: 13, color: p.sub),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              strings.readingTimeMin(post.readingTimeMin),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.sub, fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                      if (!hasCover)
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            post.formattedPublishedDate,
                            style: TextStyle(color: p.sub, fontSize: 11.5),
                          ),
                        ),
                      Text(
                        post.authorDisplayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.sub,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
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

class _PostBadge extends StatelessWidget {
  const _PostBadge({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: color),
            const SizedBox(width: 4),
          ],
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

/// Loading placeholder mirroring [PublishedPostCard].
class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const NexaryxCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NexaryxSkeleton(height: 148, radius: 20),
          Padding(
            padding: EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NexaryxSkeleton(width: 96, height: 18, radius: 999),
                SizedBox(height: 10),
                NexaryxSkeleton(height: 18, radius: 8),
                SizedBox(height: 7),
                NexaryxSkeleton(width: 210, height: 14, radius: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
