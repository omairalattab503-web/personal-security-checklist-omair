import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'cloudinary_media_service.dart';
import 'dynamic_posts_controller.dart';
import 'publishing_models.dart';
import 'widgets/cloudinary_media_widgets.dart';
import 'widgets/post_card.dart';
import 'widgets/post_content_blocks_view.dart';

/// Rich reading screen for dynamically published articles, stories, and alerts.
class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.post,
    required this.controller,
    required this.isAr,
    required this.strings,
    this.onOpenPost,
    this.onOpenCategory,
    this.onOpenTag,
    this.onInternalRoute,
    this.videoBackend = const PlatformVideoBackend(),
  });

  final PublishedPost post;
  final DynamicPostsController controller;
  final bool isAr;
  final AppStrings strings;
  final void Function(PublishedPost post)? onOpenPost;
  final void Function(String categoryId)? onOpenCategory;
  final void Function(String tagId)? onOpenTag;
  final void Function(String route)? onInternalRoute;
  final CyberelleVideoBackend videoBackend;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _scrollController = ScrollController();
  final _progress = ValueNotifier<double>(0);
  List<PublishedPost> _related = const [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateProgress);
    _loadRelated();
  }

  void _updateProgress() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) {
      _progress.value = 1;
    } else {
      _progress.value = (_scrollController.offset / max).clamp(0.0, 1.0);
    }
  }

  Future<void> _loadRelated() async {
    final items = await widget.controller.loadRelated(widget.post, limit: 3);
    if (mounted) setState(() => _related = items);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateProgress);
    _scrollController.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _openShareSheet() {
    final p = NexaryxPalette.of(context);
    final s = widget.strings;
    final post = widget.post;
    final title = post.title(widget.isAr);
    final summary = post.summary(widget.isAr);
    final shareUrl = 'https://cyberelle-security.web.app/posts/${post.slug}';
    final fullText = summary.isNotEmpty
        ? '$title\n\n$summary\n\n$shareUrl'
        : '$title\n\n$shareUrl';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.pubShareTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.sub, fontSize: 13),
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.copy_all_rounded, color: p.gold),
                title: Text(s.pubCopyText),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: fullText));
                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.pubCopiedSnack)),
                    );
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.link_rounded, color: p.info),
                title: Text(s.pubCopyLink),
                subtitle: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    shareUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 11.5),
                  ),
                ),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: shareUrl));
                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.pubCopiedSnack)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final post = widget.post;
    final s = widget.strings;
    final isAr = widget.isAr;
    final cat = widget.controller.categoryById(post.categoryId);
    final hasCover = post.coverUrls?.hasAnyValidUrl == true;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          cat?.name(isAr) ?? s.pubFeedTitle,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: s.pubShareTitle,
            onPressed: _openShareSheet,
            icon: Icon(Icons.share_outlined, color: p.text),
          ),
          ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final saved = widget.controller.isBookmarked(post.id);
              return BookmarkBounceButton(
                saved: saved,
                tooltip: saved ? s.bookmarked : s.bookmark,
                onToggle: () => widget.controller.toggleBookmark(post.id),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: ValueListenableBuilder<double>(
            valueListenable: _progress,
            builder: (context, val, _) => LinearProgressIndicator(
              value: val,
              minHeight: 3,
              backgroundColor: p.track,
              valueColor: AlwaysStoppedAnimation<Color>(p.gold),
            ),
          ),
        ),
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 42),
        children: [
          if (post.contentType == PublishedContentType.securityAlert) ...[
            _AlertBanner(severity: post.alertSeverity, strings: s),
            const SizedBox(height: 12),
          ],

          if (hasCover) ...[
            CyberelleNetworkImage(
              url: CloudinaryUrlPolicy.selectCoverUrl(
                logicalWidth: MediaQuery.sizeOf(context).width - 32,
                devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
                thumb400: post.coverUrls!.thumb400,
                card800: post.coverUrls!.card800,
                hero1200: post.coverUrls!.hero1200,
              ),
              semanticLabel: post.coverAlt(isAr),
              aspectRatio: 16 / 9.5,
              borderRadius: 22,
              unavailableLabel: s.pubMediaUnavailable,
            ),
            const SizedBox(height: 16),
          ],

          NexaryxCard(
            padding: EdgeInsets.zero,
            borderColor: p.stroke,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasCover)
                  Container(
                    height: 5,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(21),
                      ),
                      gradient: LinearGradient(
                        colors: post.contentType ==
                                PublishedContentType.securityAlert
                            ? [p.optional, p.advanced]
                            : p.brandGradient,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                if (cat != null) ...[
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      cat.name(isAr),
                      style: TextStyle(
                        color: p.gold,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                    onPressed: widget.onOpenCategory != null
                        ? () => widget.onOpenCategory!(cat.id)
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  post.title(isAr),
                  style: TextStyle(
                    fontFamily: NexaryxTheme.displayFontOf(context),
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                    height: 1.38,
                  ),
                ),
                if (post.summary(isAr).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    post.summary(isAr),
                    style: TextStyle(
                      color: p.sub,
                      fontSize: 14,
                      height: 1.62,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _DetailMeta(
                      icon: Icons.person_outline_rounded,
                      label:
                          '${s.pubByAuthorPrefix} ${post.authorDisplayName}',
                    ),
                    _DetailMeta(
                      icon: Icons.calendar_today_rounded,
                      label: post.formattedPublishedDate,
                      forceLtr: true,
                    ),
                    _DetailMeta(
                      icon: Icons.schedule_rounded,
                      label: s.readingTimeMin(post.readingTimeMin),
                    ),
                  ],
                ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (post.videoDelivery != null) ...[
            CyberelleVideoPlayer(
              streamUrl: post.videoDelivery!.streamUrl,
              posterUrl: post.videoDelivery!.posterUrl,
              durationSec: post.videoDelivery!.durationSec,
              strings: s,
              backend: widget.videoBackend,
            ),
            const SizedBox(height: 16),
          ],

          NexaryxCard(
            padding: const EdgeInsets.all(18),
            child: PostContentBlocksView(
              blocks: post.blocks(isAr),
              fallbackMarkdown: post.markdown(isAr),
              strings: s,
              isAr: isAr,
              onInternalRoute: widget.onInternalRoute,
              videoBackend: widget.videoBackend,
            ),
          ),

          if (post.galleryItems.isNotEmpty) ...[
            const SizedBox(height: 18),
            PostGalleryViewer(
              items: post.galleryItems,
              isAr: isAr,
              strings: s,
            ),
          ],

          if (post.tagIds.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tagId in post.tagIds)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '#${widget.controller.tagById(tagId)?.name(isAr) ?? tagId}',
                    ),
                    onPressed: widget.onOpenTag != null
                        ? () => widget.onOpenTag!(tagId)
                        : null,
                  ),
              ],
            ),
          ],

          if (_related.isNotEmpty && widget.onOpenPost != null) ...[
            const SizedBox(height: 24),
            Text(
              s.pubRelatedTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            for (final rel in _related) ...[
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => PublishedPostCard(
                  post: rel,
                  isAr: isAr,
                  strings: s,
                  categoryLabel:
                      widget.controller.categoryById(rel.categoryId)?.name(isAr),
                  bookmarked: widget.controller.isBookmarked(rel.id),
                  onTap: () => widget.onOpenPost!(rel),
                  onToggleBookmark: () =>
                      widget.controller.toggleBookmark(rel.id),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.severity, required this.strings});

  final PublishedAlertSeverity? severity;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final (label, color, icon) = switch (severity) {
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailMeta extends StatelessWidget {
  const _DetailMeta({
    required this.icon,
    required this.label,
    this.forceLtr = false,
  });

  final IconData icon;
  final String label;
  final bool forceLtr;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: p.gold),
        const SizedBox(width: 5),
        Flexible(
          child: forceLtr
              ? Directionality(textDirection: TextDirection.ltr, child: text)
              : text,
        ),
      ],
    );
  }
}
