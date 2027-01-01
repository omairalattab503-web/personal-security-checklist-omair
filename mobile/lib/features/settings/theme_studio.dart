import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../state/app_controller.dart';
import 'theme_studio_screen.dart';

/// Shows the sleek Theme & Typography Studio quick bottom sheet from anywhere.
///
/// Enforces **strict preview isolation**: tapping a theme card previews it
/// locally inside the modal; nothing is committed or persisted until the user
/// explicitly taps **Apply Theme**. Tapping **Revert** or dismissing the sheet
/// leaves the active theme untouched.
Future<void> showThemeStudioSheet(BuildContext context, AppController controller) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => _ThemeStudioSheetBody(controller: controller),
  );
}

class _ThemeStudioSheetBody extends StatefulWidget {
  const _ThemeStudioSheetBody({required this.controller});
  final AppController controller;

  @override
  State<_ThemeStudioSheetBody> createState() => _ThemeStudioSheetBodyState();
}

class _ThemeStudioSheetBodyState extends State<_ThemeStudioSheetBody> {
  late CyberelleThemeId _previewThemeId;

  @override
  void initState() {
    super.initState();
    _previewThemeId = widget.controller.themeController.themeId;
  }

  bool get _hasPendingChange =>
      _previewThemeId != widget.controller.themeController.themeId;

  @override
  Widget build(BuildContext context) {
    final tc = widget.controller.themeController;
    return ListenableBuilder(
      listenable: tc,
      builder: (context, _) {
        final s = widget.controller.strings;
        final p = NexaryxPalette.of(context);
        final previewDef = CyberelleThemeRegistry.byId(_previewThemeId);
        final previewData = tc.themeDataFor(_previewThemeId);

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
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
                          Text(s.themeStudioSubtitle, style: TextStyle(color: p.sub, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Isolated live preview stage inside the quick sheet
                Theme(
                  data: previewData,
                  child: ThemePreviewStage(
                    definition: previewDef,
                    isActive: !_hasPendingChange,
                    isAr: tc.isAr,
                    strings: s,
                  ),
                ),
                const SizedBox(height: 12),

                // 4 CYBERELLE Originals quick grid (isolated preview selection)
                ThemeSkinGrid(
                  controller: widget.controller,
                  previewThemeId: _previewThemeId,
                  onSelectPreview: (id) => setState(() => _previewThemeId = id),
                ),
                const SizedBox(height: 12),

                // Explicit Apply & Revert row
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('sheet-theme-revert-btn'),
                        onPressed: _hasPendingChange
                            ? () {
                                HapticFeedback.selectionClick();
                                setState(() => _previewThemeId = tc.themeId);
                              }
                            : null,
                        child: Text(
                          s.themeRevertBtn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        key: const ValueKey('sheet-theme-apply-btn'),
                        onPressed: _hasPendingChange
                            ? () async {
                                HapticFeedback.mediumImpact();
                                await tc.setThemeId(_previewThemeId);
                              }
                            : null,
                        icon: const Icon(Icons.check_rounded, size: 17),
                        label: Text(
                          _hasPendingChange
                              ? s.themeApplyBtn
                              : s.themePreviewActiveBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Launch full 20-theme studio
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final nav = Navigator.of(context);
                      nav.pop();
                      nav.push(
                        FadeSlideRoute<void>(
                          builder: (_) => ThemeStudioScreen(
                            controller: widget.controller,
                            initialPreviewThemeId: _previewThemeId,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: Text(
                      s.themeStudioExploreCta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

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
                FontStyleGrid(controller: widget.controller),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Interactive 2x2 visual grid displaying the 4 preserved CYBERELLE Originals.
///
/// When [onSelectPreview] is supplied, tapping selects strictly in local
/// preview mode without mutating persisted state.
class ThemeSkinGrid extends StatelessWidget {
  const ThemeSkinGrid({
    super.key,
    required this.controller,
    this.previewThemeId,
    this.onSelectPreview,
  });

  final AppController controller;
  final CyberelleThemeId? previewThemeId;
  final ValueChanged<CyberelleThemeId>? onSelectPreview;

  @override
  Widget build(BuildContext context) {
    final s = controller.strings;
    final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final activeId = controller.themeController.themeId;
    final selectedId = previewThemeId ?? activeId;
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
        final id = CyberelleThemeRegistry.fromSkin(skin);
        return _SkinCard(
          skin: skin,
          name: s.skinName(skin.name),
          tagline: s.skinTagline(skin.name),
          selected: selectedId == id,
          isActive: activeId == id,
          onTap: () {
            HapticFeedback.selectionClick();
            if (onSelectPreview != null) {
              onSelectPreview!(id);
            } else {
              controller.setSkin(skin);
            }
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
    required this.isActive,
    required this.onTap,
  });

  final NexaryxSkin skin;
  final String name;
  final String tagline;
  final bool selected;
  final bool isActive;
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
                if (isActive)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: preview.gold,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_rounded, size: 14, color: preview.onGold),
                  )
                else if (selected)
                  Icon(Icons.visibility_rounded, size: 18, color: preview.gold),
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
