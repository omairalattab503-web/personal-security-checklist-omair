import 'package:flutter/material.dart';

import '../presentation/visual_presentation_models.dart';
import '../theme/nexaryx_colors.dart';
import '../theme/nexaryx_theme.dart';

/// Displays an approved portrait or neutral illustration inside a face-safe,
/// focal-aligned frame with graceful error fallback and optional bottom scrim.
class PortraitFocalFrame extends StatelessWidget {
  const PortraitFocalFrame({
    super.key,
    required this.artwork,
    this.borderRadius = 20,
    this.fit = BoxFit.cover,
    this.bottomScrim = false,
    this.padding = EdgeInsets.zero,
    this.overlay,
    this.semanticLabel,
  });

  final ResolvedArtwork artwork;
  final double borderRadius;
  final BoxFit fit;
  final bool bottomScrim;
  final EdgeInsetsGeometry padding;
  final Widget? overlay;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isSquareNeutral =
        artwork.family == ArtworkFamily.neutral && artwork.aspectRatio == 1;

    Widget img = Image.asset(
      artwork.assetPath,
      fit: isSquareNeutral ? BoxFit.contain : fit,
      alignment: artwork.alignment,
      cacheWidth: artwork.cacheWidth,
      errorBuilder: (_, __, ___) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: p.softGradient,
          ),
        ),
        child: Center(
          child: Icon(artwork.fallbackIcon, size: 42, color: p.gold),
        ),
      ),
    );

    if (padding != EdgeInsets.zero || isSquareNeutral) {
      img = ColoredBox(
        color: p.lavender.withValues(
          alpha: p.brightness == Brightness.dark ? 0.35 : 0.7,
        ),
        child: Padding(
          padding: padding == EdgeInsets.zero ? const EdgeInsets.all(18) : padding,
          child: img,
        ),
      );
    }

    Widget frame = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: artwork.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            img,
            if (bottomScrim)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.52, 1.0],
                    colors: [
                      Colors.transparent,
                      Color(0x2807070D),
                      Color(0xDD07070D),
                    ],
                  ),
                ),
              ),
            if (overlay != null) overlay!,
          ],
        ),
      ),
    );

    if (artwork.isDecorative && semanticLabel == null) {
      return ExcludeSemantics(child: frame);
    }
    if (semanticLabel != null) {
      return Semantics(
        label: semanticLabel,
        image: true,
        child: frame,
      );
    }
    return frame;
  }
}

/// Editorial wide-banner composer for `youth_wide_hero.webp` and
/// `cyberelle_hero_wide.webp` that **NEVER horizontally flips portraits** and
/// **NEVER allows Arabic RTL or English LTR text to overlap the subject's face**.
///
/// Layout policy:
/// - `maxWidth >= 340` AND `textScale <= 1.25`: places localized text inside
///   the **physical LEFT 54%** over a left-to-right dark gradient scrim.
/// - `maxWidth < 340` OR `textScale > 1.25`: stacks the `16:9` artwork cleanly
///   on top with the localized text panel directly below.
class YouthWideHeroBanner extends StatelessWidget {
  const YouthWideHeroBanner({
    super.key,
    required this.artwork,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.height = 148,
    this.borderRadius = 20,
    this.compactBottomCorners = false,
  });

  final ResolvedArtwork artwork;
  final String eyebrow;
  final String title;
  final String subtitle;
  final double height;
  final double borderRadius;
  final bool compactBottomCorners;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ts = MediaQuery.textScalerOf(context).scale(1.0);
    final radius = compactBottomCorners
        ? BorderRadius.vertical(top: Radius.circular(borderRadius))
        : BorderRadius.circular(borderRadius);

    return LayoutBuilder(
      builder: (context, constraints) {
        final canOverlayLeft = constraints.maxWidth >= 340 &&
            ts <= 1.25 &&
            height >= 132 &&
            artwork.preferPhysicalLeftTextZone;
        final textContent = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
              ),
              child: Text(
                eyebrow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: NexaryxTheme.labelFontOf(context),
                  color: Colors.white,
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.displayFontOf(context),
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                height: 1.22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.bodyFontOf(context),
                color: Colors.white.withValues(alpha: 0.84),
                fontSize: 11.0,
                height: 1.28,
              ),
            ),
          ],
        );

        final imageWidget = ExcludeSemantics(
          child: Image.asset(
            artwork.assetPath,
            fit: BoxFit.cover,
            alignment: artwork.alignment,
            cacheWidth: artwork.cacheWidth,
            errorBuilder: (_, __, ___) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [p.heroGradient.first, p.heroGradient.last],
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );

        if (canOverlayLeft) {
          final textDir = Directionality.of(context);
          return ClipRRect(
            borderRadius: radius,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Directionality(
                // Physical LTR positioning anchors negative-space text on the LEFT
                // so it never overlaps the subject positioned on the RIGHT.
                textDirection: TextDirection.ltr,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    imageWidget,
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          stops: [0.0, 0.50, 0.72, 1.0],
                          colors: [
                            Color(0xEE07070D),
                            Color(0xCC07070D),
                            Color(0x3307070D),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      top: 10,
                      bottom: 10,
                      width: constraints.maxWidth * 0.54,
                      child: Align(
                        alignment: Alignment.center,
                        child: Directionality(
                          textDirection: textDir,
                          child: SizedBox(
                            width: double.infinity,
                            child: textContent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Compact width / large text / non-left-space hero: stack cleanly so
        // zero text ever overlaps the portrait face.
        return ClipRRect(
          borderRadius: radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: imageWidget,
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF0E0E1A),
                      p.brightness == Brightness.dark
                          ? p.panel
                          : const Color(0xFF1D162C),
                    ],
                  ),
                ),
                child: textContent,
              ),
            ],
          ),
        );
      },
    );
  }
}
