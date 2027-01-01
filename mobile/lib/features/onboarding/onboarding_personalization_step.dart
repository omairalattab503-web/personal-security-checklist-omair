import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/adaptive_artwork_card.dart';

/// Step 1 of Onboarding — temporary, RAM-only visual style selector.
///
/// Privacy Guarantee:
/// Selection lives solely in the parent `OnboardingScreen`'s local state and
/// is never persisted as a user identity or gender field.
class OnboardingPersonalizationStep extends StatelessWidget {
  const OnboardingPersonalizationStep({
    super.key,
    required this.strings,
    required this.selectedCue,
    required this.activeThemeId,
    required this.onSelectCue,
  });

  final AppStrings strings;
  final OnboardingVisualCue? selectedCue;
  final CyberelleThemeId activeThemeId;
  final ValueChanged<OnboardingVisualCue> onSelectCue;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final youthArt = VisualPresentationResolver.resolve(
      themeId: activeThemeId,
      placement: ArtworkPlacement.onboardingPersonalizationYouth,
    );
    final feminineArt = VisualPresentationResolver.resolve(
      themeId: activeThemeId,
      placement: ArtworkPlacement.onboardingPersonalizationFeminine,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.obPersonalizeTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.displayFontOf(context),
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: p.text,
              height: 1.28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            strings.obPersonalizeSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 13.8,
              color: p.sub,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),

          // Prominent visual pair: Youth & Feminine cards side-by-side
          // (stacks cleanly on narrow/large-text screens to avoid crowding).
          LayoutBuilder(
            builder: (context, constraints) {
              final ts = MediaQuery.textScalerOf(context).scale(1.0);
              final useRow = constraints.maxWidth >= 290 && ts <= 1.35;
              final youthCard = _PortraitChoiceCard(
                key: const ValueKey('ob-choice-youth'),
                title: strings.obChoiceYouthTitle,
                subtitle: strings.obChoiceYouthSubtitle,
                artwork: youthArt,
                accentColors: const [Color(0xFF38BDF8), Color(0xFF6366F1)],
                selected: selectedCue == OnboardingVisualCue.youth,
                onTap: () => onSelectCue(OnboardingVisualCue.youth),
              );
              final feminineCard = _PortraitChoiceCard(
                key: const ValueKey('ob-choice-feminine'),
                title: strings.obChoiceFeminineTitle,
                subtitle: strings.obChoiceFeminineSubtitle,
                artwork: feminineArt,
                accentColors: const [Color(0xFFD62976), Color(0xFF962FBF)],
                selected: selectedCue == OnboardingVisualCue.feminine,
                onTap: () => onSelectCue(OnboardingVisualCue.feminine),
              );

              if (useRow) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: youthCard),
                      const SizedBox(width: 12),
                      Expanded(child: feminineCard),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  youthCard,
                  const SizedBox(height: 12),
                  feminineCard,
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Neutral Manual Choice Card showing multi-theme swatches
          _ManualChoiceCard(
            key: const ValueKey('ob-choice-manual'),
            title: strings.obChoiceManualTitle,
            subtitle: strings.obChoiceManualSubtitle,
            selected: selectedCue == OnboardingVisualCue.manual,
            onTap: () => onSelectCue(OnboardingVisualCue.manual),
          ),
          const SizedBox(height: 14),

          // Inline privacy-first guarantee & feature equality note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.tint.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.privacy_tip_outlined, size: 17, color: p.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.obPersonalizePrivacyNote,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.bodyFontOf(context),
                          fontSize: 11.4,
                          color: p.text,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        strings.obSameFeaturesNote,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.bodyFontOf(context),
                          fontSize: 11.2,
                          color: p.sub,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PortraitChoiceCard extends StatelessWidget {
  const _PortraitChoiceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.artwork,
    required this.accentColors,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final ResolvedArtwork artwork;
  final List<Color> accentColors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableMotion ? Duration.zero : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? accentColors.first : p.line,
                width: selected ? 2.4 : 1.1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: accentColors.first.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    PortraitFocalFrame(
                      artwork: artwork,
                      borderRadius: 14,
                      bottomScrim: true,
                    ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: AnimatedContainer(
                        duration: disableMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: selected
                              ? LinearGradient(colors: accentColors)
                              : null,
                          color: selected
                              ? null
                              : const Color(0x8807070D),
                          border: Border.all(
                            color: Colors.white.withValues(
                              alpha: selected ? 0.95 : 0.65,
                            ),
                            width: 1.5,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.bodyFontOf(context),
                          fontSize: 11.2,
                          color: p.sub,
                          height: 1.35,
                        ),
                      ),
                    ],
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

class _ManualChoiceCard extends StatelessWidget {
  const _ManualChoiceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    const swatchColors = [
      Color(0xFF0EA5E9),
      Color(0xFF10B981),
      Color(0xFFD97706),
      Color(0xFF962FBF),
      Color(0xFFD62976),
    ];

    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableMotion ? Duration.zero : const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? p.gold : p.line,
                width: selected ? 2.2 : 1.1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: p.softGradient,
                    ),
                    border: Border.all(color: p.stroke),
                  ),
                  child: Icon(Icons.palette_outlined, color: p.gold, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.bodyFontOf(context),
                          fontSize: 11.4,
                          color: p.sub,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (final c in swatchColors)
                            Container(
                              width: 14,
                              height: 14,
                              margin: const EdgeInsetsDirectional.only(end: 5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  width: 1,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? p.gold : Colors.transparent,
                    border: Border.all(
                      color: selected ? p.gold : p.stroke,
                      width: 1.6,
                    ),
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, size: 15, color: t.onPrimary)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
