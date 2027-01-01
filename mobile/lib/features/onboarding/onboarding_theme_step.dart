import 'package:flutter/material.dart';

import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/adaptive_artwork_card.dart';
import '../../state/app_controller.dart';

/// Step 2 of Onboarding — personalized editorial introduction paired with
/// live theme recommendations and unrestricted access to all 20 themes.
class OnboardingThemeStep extends StatefulWidget {
  const OnboardingThemeStep({
    super.key,
    required this.controller,
    required this.temporaryCue,
  });

  final AppController controller;
  final OnboardingVisualCue temporaryCue;

  @override
  State<OnboardingThemeStep> createState() => _OnboardingThemeStepState();
}

class _OnboardingThemeStepState extends State<OnboardingThemeStep> {
  bool _showAllThemes = false;

  @override
  void initState() {
    super.initState();
    _showAllThemes = widget.temporaryCue == OnboardingVisualCue.manual;
  }

  @override
  void didUpdateWidget(covariant OnboardingThemeStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.temporaryCue != widget.temporaryCue &&
        widget.temporaryCue == OnboardingVisualCue.manual) {
      _showAllThemes = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.strings;
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final cue = widget.temporaryCue;
    final isAr = c.isAr;

    final introArt = VisualPresentationResolver.resolve(
      themeId: c.themeId,
      placement: ArtworkPlacement.onboardingIntro,
      temporaryCue: cue,
    );

    final (introTitle, introBody) = switch (cue) {
      OnboardingVisualCue.youth => (s.obIntroYouthTitle, s.obIntroYouthBody),
      OnboardingVisualCue.feminine => (
          s.obIntroFeminineTitle,
          s.obIntroFeminineBody,
        ),
      OnboardingVisualCue.manual => (s.obIntroManualTitle, s.obIntroManualBody),
    };

    final recommendedIds = VisualPresentationResolver.recommendedThemesFor(cue);
    final displayedIds = (_showAllThemes || cue == OnboardingVisualCue.manual)
        ? CyberelleThemeId.values
        : recommendedIds;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compact editorial intro hero card (portrait thumbnail + headline)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.stroke),
              boxShadow: [
                BoxShadow(
                  color: t.shadowColor,
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  child: PortraitFocalFrame(
                    artwork: introArt,
                    borderRadius: 14,
                    padding: introArt.family == ArtworkFamily.neutral
                        ? const EdgeInsets.all(8)
                        : EdgeInsets.zero,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        introTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 16.2,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        introBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.bodyFontOf(context),
                          fontSize: 12.2,
                          color: p.sub,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Section header + toggle for all 20 themes
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                (_showAllThemes || cue == OnboardingVisualCue.manual)
                    ? s.obViewAllThemes
                    : s.obRecommendedThemesTitle,
                style: TextStyle(
                  fontFamily: NexaryxTheme.displayFontOf(context),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
              if (cue != OnboardingVisualCue.manual)
                TextButton.icon(
                  key: const ValueKey('ob-toggle-all-themes'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(() => _showAllThemes = !_showAllThemes),
                  icon: Icon(
                    _showAllThemes
                        ? Icons.auto_awesome_outlined
                        : Icons.grid_view_rounded,
                    size: 16,
                    color: p.gold,
                  ),
                  label: Text(
                    _showAllThemes ? s.obShowRecommended : s.obViewAllThemes,
                    style: TextStyle(
                      color: p.gold,
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Theme swatch cards (responsive 2-column grid)
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 480 ? 3 : 2;
              const spacing = 10.0;
              final itemW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final id in displayedIds)
                    SizedBox(
                      width: itemW,
                      child: _ThemeOptionCard(
                        definition: CyberelleThemeRegistry.byId(id),
                        isAr: isAr,
                        selected: c.themeId == id,
                        onTap: () => c.themeController.setThemeId(id),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.definition,
    required this.isAr,
    required this.selected,
    required this.onTap,
  });

  final CyberelleThemeDefinition definition;
  final bool isAr;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = definition.palette;
    final outer = NexaryxPalette.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final name = definition.name(isAr);
    final modeIcon = definition.brightness == Brightness.dark
        ? Icons.dark_mode_rounded
        : Icons.light_mode_rounded;

    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('ob-theme-${definition.id.name}'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableMotion ? Duration.zero : const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? outer.gold : pal.stroke,
                width: selected ? 2.4 : 1.1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(colors: pal.heroGradient),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      selected ? Icons.check_circle_rounded : modeIcon,
                      size: 16,
                      color: selected ? pal.gold : pal.sub,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.displayFontOf(context),
                    fontSize: 12.6,
                    fontWeight: FontWeight.w800,
                    color: pal.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  definition.tagline(isAr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.bodyFontOf(context),
                    fontSize: 10.6,
                    color: pal.sub,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
