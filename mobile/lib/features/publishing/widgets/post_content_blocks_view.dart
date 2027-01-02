import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/nexaryx_colors.dart';
import '../../../core/theme/nexaryx_theme.dart';
import '../../../core/utils/link_launcher.dart';
import '../../../core/widgets/nexaryx_markdown.dart';
import '../publishing_models.dart';
import 'cloudinary_media_widgets.dart';

/// Pure-Flutter renderer for all 9 M5 structured [PostContentBlock] types.
///
/// Safety guarantees:
/// - Zero raw HTML or executable script rendering.
/// - Delegates paragraph inline formatting to [NexaryxMarkdown].
/// - Validates external links strictly through [LinkLauncher.openExternal].
class PostContentBlocksView extends StatelessWidget {
  const PostContentBlocksView({
    super.key,
    required this.blocks,
    required this.fallbackMarkdown,
    required this.strings,
    this.isAr = true,
    this.onInternalRoute,
    this.videoBackend = const PlatformVideoBackend(),
  });

  final List<PostContentBlock> blocks;
  final String fallbackMarkdown;
  final AppStrings strings;
  final bool isAr;
  final void Function(String route)? onInternalRoute;
  final CyberelleVideoBackend videoBackend;

  @override
  Widget build(BuildContext context) {
    final dir = isAr ? TextDirection.rtl : TextDirection.ltr;
    if (blocks.isEmpty) {
      if (fallbackMarkdown.trim().isEmpty) return const SizedBox.shrink();
      return Directionality(
        textDirection: dir,
        child: NexaryxMarkdown(
          data: fallbackMarkdown,
          textDirection: dir,
          fontSize: 15,
          onInternalRoute: onInternalRoute,
          onExternalFailed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.openLinkFailed)),
            );
          },
        ),
      );
    }

    return Directionality(
      textDirection: dir,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < blocks.length; i++) ...[
              if (i > 0) SizedBox(height: _spacingFor(blocks[i].type)),
              _buildBlock(context, blocks[i], dir),
            ],
          ],
        ),
      ),
    );
  }

  double _spacingFor(PostBlockType type) {
    return switch (type) {
      PostBlockType.heading => 20,
      PostBlockType.calloutWarning ||
      PostBlockType.quote ||
      PostBlockType.linkCard ||
      PostBlockType.image ||
      PostBlockType.video =>
        16,
      _ => 12,
    };
  }

  Widget _buildBlock(
    BuildContext context,
    PostContentBlock block,
    TextDirection dir,
  ) {
    final p = NexaryxPalette.of(context);
    final bodyFont = NexaryxTheme.bodyFontOf(context);
    final displayFont = NexaryxTheme.displayFontOf(context);

    switch (block.type) {
      case PostBlockType.heading:
        final isH2 = block.level <= 2;
        return Text(
          block.text,
          style: TextStyle(
            fontFamily: displayFont,
            fontSize: isH2 ? 20 : 17,
            fontWeight: isH2 ? FontWeight.w800 : FontWeight.w700,
            color: isH2 ? p.gold : p.text,
            height: 1.38,
          ),
        );

      case PostBlockType.paragraph:
        return NexaryxMarkdown(
          data: block.text,
          textDirection: dir,
          fontSize: 15,
          onInternalRoute: onInternalRoute,
          onExternalFailed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.openLinkFailed)),
            );
          },
        );

      case PostBlockType.bulletList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in block.items)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 6, bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: p.gold,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontFamily: bodyFont,
                          fontSize: 14.8,
                          color: p.text,
                          height: 1.65,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case PostBlockType.orderedList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < block.items.length; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.tint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.stroke),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: p.gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        block.items[i],
                        style: TextStyle(
                          fontFamily: bodyFont,
                          fontSize: 14.8,
                          color: p.text,
                          height: 1.65,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case PostBlockType.quote:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.tint.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(14),
            border: BorderDirectional(
              start: BorderSide(color: p.gold, width: 3.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                block.text,
                style: TextStyle(
                  fontFamily: bodyFont,
                  fontSize: 14.6,
                  fontStyle: FontStyle.italic,
                  color: p.text,
                  height: 1.65,
                ),
              ),
              if (block.attribution != null &&
                  block.attribution!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '— ${block.attribution}',
                  style: TextStyle(
                    fontFamily: NexaryxTheme.labelFontOf(context),
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                    color: p.gold,
                  ),
                ),
              ],
            ],
          ),
        );

      case PostBlockType.calloutWarning:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.optional.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.optional.withValues(alpha: 0.45)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: p.optional, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (block.title != null && block.title!.isNotEmpty)
                          ? block.title!
                          : strings.pubWarningLabel,
                      style: TextStyle(
                        fontFamily: displayFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: p.optional,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      block.text,
                      style: TextStyle(
                        fontFamily: bodyFont,
                        fontSize: 13.8,
                        color: p.text,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case PostBlockType.linkCard:
        final href = block.url ?? '';
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final ok = await LinkLauncher.openExternal(href);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(strings.openLinkFailed)),
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.stroke),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.link_rounded, color: p.gold, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        block.title ?? href,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: displayFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                      if (block.description != null &&
                          block.description!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          block.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.sub,
                            fontSize: 12.2,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 3),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          LinkLauncher.hostLabel(href),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.gold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.open_in_new_rounded, size: 17, color: p.gold),
              ],
            ),
          ),
        );

      case PostBlockType.image:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CyberelleNetworkImage(
              url: block.url ?? '',
              semanticLabel: block.alt,
              aspectRatio: 16 / 10,
              borderRadius: 16,
              unavailableLabel: strings.pubMediaUnavailable,
            ),
            if (block.caption != null && block.caption!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                block.caption!,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.sub, fontSize: 12.2, height: 1.4),
              ),
            ],
          ],
        );

      case PostBlockType.video:
        return CyberelleVideoPlayer(
          streamUrl: block.streamUrl ?? '',
          posterUrl: block.posterUrl ?? '',
          strings: strings,
          durationSec: block.durationSec,
          caption: block.caption,
          backend: videoBackend,
        );
    }
  }
}
