import 'package:flutter/material.dart';

import '../theme/nexaryx_colors.dart';
import 'animated_ui.dart';

/// Displays transparent RGBA 3D CYBERELLE artwork on a soft theme-aware
/// surface so visuals look harmonious in all 4 light/dark themes.
class CyberelleArtBadge extends StatelessWidget {
  const CyberelleArtBadge({
    super.key,
    required this.assetPath,
    this.size = 48,
    this.padding = 4,
    this.radius = 14,
    this.fallbackIcon = Icons.shield_outlined,
    this.fallbackColors,
    this.dimmed = false,
  });

  final String assetPath;
  final double size;
  final double padding;
  final double radius;
  final IconData fallbackIcon;
  final List<Color>? fallbackColors;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 4.0);
    final cachePx = ((size - padding * 2) * dpr).round().clamp(64, 384);

    final image = Image.asset(
      assetPath,
      width: size - padding * 2,
      height: size - padding * 2,
      fit: BoxFit.contain,
      cacheWidth: cachePx,
      errorBuilder: (_, __, ___) => GradientMedallion(
        icon: fallbackIcon,
        colors: fallbackColors ?? p.heroGradient,
        size: size,
        iconSize: size * 0.46,
        radius: radius,
      ),
    );

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: isDark
              ? p.lavender.withValues(alpha: 0.42)
              : p.lavender.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: p.stroke.withValues(alpha: isDark ? 0.6 : 0.9),
          ),
        ),
        child: dimmed
            ? Opacity(
                opacity: 0.38,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Colors.grey,
                    BlendMode.saturation,
                  ),
                  child: image,
                ),
              )
            : image,
      ),
    );
  }
}

/// Compact empty-state illustration with automatic fallback to `GradientMedallion`.
class CyberelleEmptyArt extends StatelessWidget {
  const CyberelleEmptyArt({
    super.key,
    required this.assetPath,
    required this.fallbackIcon,
    this.size = 86,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 4.0);
    final cachePx = (size * dpr).round().clamp(64, 320);

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          cacheWidth: cachePx,
          errorBuilder: (_, __, ___) => Center(
            child: GradientMedallion(
              icon: fallbackIcon,
              colors: [p.gold, p.accentSecondary],
              size: 62,
              iconSize: 30,
              radius: 20,
            ),
          ),
        ),
      ),
    );
  }
}
