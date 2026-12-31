import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../state/app_controller.dart';

/// Shows the sleek Theme & Typography Studio bottom sheet from anywhere.
Future<void> showThemeStudioSheet(BuildContext context, AppController controller) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.strings;
          final p = NexaryxPalette.of(context);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GradientMedallion(
                        icon: Icons.palette_rounded,
                        colors: [p.gold, p.accentSecondary],
                        size: 40,
                        iconSize: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.themeStudioTitle, style: Theme.of(context).textTheme.titleLarge),
                            Text(s.themeStudioSubtitle, style: TextStyle(color: p.sub, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ThemeSkinGrid(controller: controller),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      GradientMedallion(
                        icon: Icons.text_fields_rounded,
                        colors: [p.accentSecondary, p.info],
                        size: 36,
                        iconSize: 19,
                        radius: 11,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.fontStudioTitle, style: Theme.of(context).textTheme.titleMedium),
                            Text(s.fontStudioSubtitle, style: TextStyle(color: p.sub, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FontStyleGrid(controller: controller),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Interactive 2x2 visual grid displaying all 4 designer skins with live previews.
class ThemeSkinGrid extends StatelessWidget {
  const ThemeSkinGrid({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: NexaryxSkin.values.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: (116 * ts).roundToDouble(),
      ),
      itemBuilder: (_, index) {
        final skin = NexaryxSkin.values[index];
        return _SkinCard(
          skin: skin,
          name: s.skinName(skin.name),
          tagline: s.skinTagline(skin.name),
          selected: controller.skin == skin,
          onTap: () {
            HapticFeedback.selectionClick();
            controller.setSkin(skin);
          },
        );
      },
    );
  }
}

/// Interactive 2x2 grid where each font card renders live in its OWN font family!
class FontStyleGrid extends StatelessWidget {
  const FontStyleGrid({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: NexaryxFontStyle.values.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: (106 * ts).roundToDouble(),
      ),
      itemBuilder: (_, index) {
        final style = NexaryxFontStyle.values[index];
        return _FontCard(
          style: style,
          name: s.fontStyleName(style.name),
          subtitle: s.fontStyleSample(style.name),
          previewText: s.fontPreviewPhrase,
          selected: controller.fontStyle == style,
          onTap: () {
            HapticFeedback.selectionClick();
            controller.setFontStyle(style);
          },
        );
      },
    );
  }
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.style,
    required this.name,
    required this.subtitle,
    required this.previewText,
    required this.selected,
    required this.onTap,
  });

  final NexaryxFontStyle style;
  final String name;
  final String subtitle;
  final String previewText;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ScaleTap(
      onTap: onTap,
      scale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? p.tint : p.surface,
          border: Border.all(
            color: selected ? p.gold : p.line,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: p.glowA.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    previewText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: style.displayFamily,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: selected ? p.gold : p.text,
                      height: 1.25,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 17, color: p.gold),
              ],
            ),
            const Spacer(),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: style.displayFamily,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: p.text,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: style.bodyFamily,
                fontSize: 10.5,
                color: p.sub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkinCard extends StatelessWidget {
  const _SkinCard({
    required this.skin,
    required this.name,
    required this.tagline,
    required this.selected,
    required this.onTap,
  });

  final NexaryxSkin skin;
  final String name;
  final String tagline;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = NexaryxPalette.forSkin(skin);
    return ScaleTap(
      onTap: onTap,
      scale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [preview.surface, preview.tint],
          ),
          border: Border.all(
            color: selected ? preview.gold : preview.line,
            width: selected ? 2.2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: preview.glowA.withValues(alpha: 0.34),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Dot(preview.gold),
                const SizedBox(width: 5),
                _Dot(preview.accentSecondary),
                const SizedBox(width: 5),
                _Dot(preview.glowB),
                const Spacer(),
                AnimatedScale(
                  scale: selected ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: preview.gold,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_rounded, size: 14, color: preview.onGold),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: preview.text,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tagline,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: preview.sub, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 6),
        ],
      ),
    );
  }
}
