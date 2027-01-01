import 'package:flutter/material.dart';

import '../assets/cyberelle_assets.dart';
import '../theme/cyberelle_theme_models.dart';
import 'visual_presentation_models.dart';

/// Deterministic, pure-Dart presentation resolver connecting CYBERELLE's 20
/// themes with approved youth portraits, feminine mascot illustrations, and
/// neutral cybersecurity artwork.
///
/// Guarantees:
/// - **Zero gender inference**: artwork families belong to themes, not users.
/// - **All 20 themes mapped explicitly** (`7` youth, `7` feminine, `6` neutral).
/// - **Temporary cue scoped strictly to onboarding**: outside onboarding
///   placements, [temporaryCue] is ignored completely.
/// - **Graceful neutral fallback** for every context.
class VisualPresentationResolver {
  const VisualPresentationResolver._();

  static const String commonHeroWideAsset =
      'assets/images/cyberelle/cyberelle_hero_wide.webp';
  static const String commonIconPortraitAsset =
      'assets/images/cyberelle/cyberelle_icon_portrait.webp';

  static const Map<CyberelleThemeId, ArtworkFamily> _themeFamilies = {
    // Youth editorial dark/tech themes (7)
    CyberelleThemeId.quantumBlue: ArtworkFamily.youth,
    CyberelleThemeId.cyberMatrix: ArtworkFamily.youth,
    CyberelleThemeId.neonCyberpunk: ArtworkFamily.youth,
    CyberelleThemeId.obsidianGold: ArtworkFamily.youth,
    CyberelleThemeId.rainyNight: ArtworkFamily.youth,
    CyberelleThemeId.moonlight: ArtworkFamily.youth,
    CyberelleThemeId.newYear: ArtworkFamily.youth,

    // Feminine CYBERELLE heritage & luminous themes (7)
    CyberelleThemeId.instaLight: ArtworkFamily.feminine,
    CyberelleThemeId.instaDark: ArtworkFamily.feminine,
    CyberelleThemeId.auroraViolet: ArtworkFamily.feminine,
    CyberelleThemeId.springBlossom: ArtworkFamily.feminine,
    CyberelleThemeId.goldenSunset: ArtworkFamily.feminine,
    CyberelleThemeId.eidElegance: ArtworkFamily.feminine,
    CyberelleThemeId.pearlPlatinum: ArtworkFamily.feminine,

    // Neutral atmospheric / cultural / seasonal themes (6)
    CyberelleThemeId.summerBreeze: ArtworkFamily.neutral,
    CyberelleThemeId.autumnAmber: ArtworkFamily.neutral,
    CyberelleThemeId.winterFrost: ArtworkFamily.neutral,
    CyberelleThemeId.emeraldForest: ArtworkFamily.neutral,
    CyberelleThemeId.ramadanSerenity: ArtworkFamily.neutral,
    CyberelleThemeId.yemeniHeritage: ArtworkFamily.neutral,
  };

  /// Curated theme recommendations shown first on Onboarding Step 2.
  /// Every user always retains unrestricted access to all 20 themes via
  /// "View All Themes".
  static const List<CyberelleThemeId> youthRecommendations = [
    CyberelleThemeId.quantumBlue,
    CyberelleThemeId.cyberMatrix,
    CyberelleThemeId.neonCyberpunk,
    CyberelleThemeId.obsidianGold,
    CyberelleThemeId.rainyNight,
    CyberelleThemeId.moonlight,
    CyberelleThemeId.newYear,
    CyberelleThemeId.emeraldForest,
  ];

  static const List<CyberelleThemeId> feminineRecommendations = [
    CyberelleThemeId.instaLight,
    CyberelleThemeId.instaDark,
    CyberelleThemeId.auroraViolet,
    CyberelleThemeId.springBlossom,
    CyberelleThemeId.goldenSunset,
    CyberelleThemeId.eidElegance,
    CyberelleThemeId.pearlPlatinum,
    CyberelleThemeId.yemeniHeritage,
  ];

  static ArtworkFamily familyForTheme(CyberelleThemeId themeId) =>
      _themeFamilies[themeId] ?? ArtworkFamily.neutral;

  static ArtworkFamily familyForCue(OnboardingVisualCue cue) => switch (cue) {
        OnboardingVisualCue.youth => ArtworkFamily.youth,
        OnboardingVisualCue.feminine => ArtworkFamily.feminine,
        OnboardingVisualCue.manual => ArtworkFamily.neutral,
      };

  static List<CyberelleThemeId> recommendedThemesFor(OnboardingVisualCue cue) =>
      switch (cue) {
        OnboardingVisualCue.youth => youthRecommendations,
        OnboardingVisualCue.feminine => feminineRecommendations,
        OnboardingVisualCue.manual => CyberelleThemeId.values,
      };

  static bool _isOnboardingPlacement(ArtworkPlacement placement) =>
      placement == ArtworkPlacement.onboardingWelcome ||
      placement == ArtworkPlacement.onboardingPersonalizationYouth ||
      placement == ArtworkPlacement.onboardingPersonalizationFeminine ||
      placement == ArtworkPlacement.onboardingPersonalizationManual ||
      placement == ArtworkPlacement.onboardingIntro ||
      placement == ArtworkPlacement.onboardingCompletion;

  static ResolvedArtwork resolve({
    required CyberelleThemeId themeId,
    required ArtworkPlacement placement,
    OnboardingVisualCue? temporaryCue,
  }) {
    final effectiveFamily = (_isOnboardingPlacement(placement) && temporaryCue != null)
        ? familyForCue(temporaryCue)
        : familyForTheme(themeId);

    return switch (placement) {
      ArtworkPlacement.onboardingWelcome => const ResolvedArtwork(
          assetPath: commonHeroWideAsset,
          aspectRatio: 16 / 9,
          alignment: Alignment(0.35, -0.25),
          family: ArtworkFamily.neutral,
          fallbackIcon: Icons.shield_rounded,
          cacheWidth: 960,
        ),
      ArtworkPlacement.onboardingPersonalizationYouth => const ResolvedArtwork(
          assetPath: CyberelleAssets.youthPortraitHero,
          aspectRatio: 3 / 4,
          alignment: Alignment(0.0, -0.32),
          family: ArtworkFamily.youth,
          fallbackIcon: Icons.verified_user_rounded,
          cacheWidth: 640,
        ),
      ArtworkPlacement.onboardingPersonalizationFeminine =>
        const ResolvedArtwork(
          assetPath: CyberelleAssets.mascotPortrait,
          aspectRatio: 3 / 4,
          alignment: Alignment(0.0, -0.35),
          family: ArtworkFamily.feminine,
          fallbackIcon: Icons.auto_awesome_rounded,
          cacheWidth: 640,
        ),
      ArtworkPlacement.onboardingPersonalizationManual => const ResolvedArtwork(
          assetPath: CyberelleAssets.learningFundamentals,
          aspectRatio: 1,
          alignment: Alignment.center,
          family: ArtworkFamily.neutral,
          fallbackIcon: Icons.palette_rounded,
          cacheWidth: 384,
        ),
      ArtworkPlacement.onboardingIntro => switch (effectiveFamily) {
          ArtworkFamily.youth => const ResolvedArtwork(
              assetPath: CyberelleAssets.youthPortraitHero,
              aspectRatio: 3 / 4,
              alignment: Alignment(0.0, -0.32),
              family: ArtworkFamily.youth,
              fallbackIcon: Icons.security_rounded,
              cacheWidth: 720,
            ),
          ArtworkFamily.feminine => const ResolvedArtwork(
              assetPath: CyberelleAssets.onboardingPrivacy,
              aspectRatio: 3 / 4,
              alignment: Alignment(0.0, -0.28),
              family: ArtworkFamily.feminine,
              fallbackIcon: Icons.verified_user_rounded,
              cacheWidth: 720,
            ),
          ArtworkFamily.neutral => const ResolvedArtwork(
              assetPath: CyberelleAssets.learningFundamentals,
              aspectRatio: 1,
              alignment: Alignment.center,
              family: ArtworkFamily.neutral,
              fallbackIcon: Icons.shield_outlined,
              cacheWidth: 384,
            ),
        },
      ArtworkPlacement.onboardingCompletion => switch (effectiveFamily) {
          ArtworkFamily.youth => const ResolvedArtwork(
              assetPath: CyberelleAssets.youthPortraitHero,
              aspectRatio: 3 / 4,
              alignment: Alignment(0.0, -0.32),
              family: ArtworkFamily.youth,
              fallbackIcon: Icons.verified_user_rounded,
              cacheWidth: 720,
            ),
          ArtworkFamily.feminine => const ResolvedArtwork(
              assetPath: CyberelleAssets.onboardingEmpowerment,
              aspectRatio: 3 / 4,
              alignment: Alignment(0.0, -0.28),
              family: ArtworkFamily.feminine,
              fallbackIcon: Icons.auto_awesome_rounded,
              cacheWidth: 720,
            ),
          ArtworkFamily.neutral => const ResolvedArtwork(
              assetPath: CyberelleAssets.achievementLearningMilestone,
              aspectRatio: 1,
              alignment: Alignment.center,
              family: ArtworkFamily.neutral,
              fallbackIcon: Icons.workspace_premium_rounded,
              cacheWidth: 384,
            ),
        },
      ArtworkPlacement.homeBanner => switch (effectiveFamily) {
          ArtworkFamily.youth => const ResolvedArtwork(
              assetPath: CyberelleAssets.youthWideHero,
              aspectRatio: 16 / 9,
              alignment: Alignment(0.55, -0.32),
              family: ArtworkFamily.youth,
              fallbackIcon: Icons.shield_rounded,
              cacheWidth: 1024,
              preferPhysicalLeftTextZone: true,
            ),
          ArtworkFamily.feminine => const ResolvedArtwork(
              assetPath: commonHeroWideAsset,
              aspectRatio: 16 / 9,
              alignment: Alignment(0.45, -0.25),
              family: ArtworkFamily.feminine,
              fallbackIcon: Icons.auto_awesome_rounded,
              cacheWidth: 1024,
            ),
          ArtworkFamily.neutral => const ResolvedArtwork(
              assetPath: CyberelleAssets.learningFundamentals,
              aspectRatio: 1,
              alignment: Alignment.center,
              family: ArtworkFamily.neutral,
              fallbackIcon: Icons.shield_outlined,
              cacheWidth: 384,
            ),
        },
      ArtworkPlacement.protectionIntro => switch (effectiveFamily) {
          ArtworkFamily.youth => const ResolvedArtwork(
              assetPath: CyberelleAssets.youthPortraitHero,
              aspectRatio: 3 / 4,
              alignment: Alignment(0.0, -0.28),
              family: ArtworkFamily.youth,
              fallbackIcon: Icons.phonelink_lock_rounded,
              cacheWidth: 520,
            ),
          ArtworkFamily.feminine => const ResolvedArtwork(
              assetPath: CyberelleAssets.onboardingPrivacy,
              aspectRatio: 3 / 4,
              alignment: Alignment(0.0, -0.28),
              family: ArtworkFamily.feminine,
              fallbackIcon: Icons.verified_user_rounded,
              cacheWidth: 520,
            ),
          ArtworkFamily.neutral => const ResolvedArtwork(
              assetPath: CyberelleAssets.protectionSmartphoneProtection,
              aspectRatio: 1,
              alignment: Alignment.center,
              family: ArtworkFamily.neutral,
              fallbackIcon: Icons.phonelink_lock_rounded,
              cacheWidth: 384,
            ),
        },
      ArtworkPlacement.learningCover => switch (effectiveFamily) {
          ArtworkFamily.youth => const ResolvedArtwork(
              assetPath: CyberelleAssets.youthWideHero,
              aspectRatio: 16 / 9,
              alignment: Alignment(0.55, -0.32),
              family: ArtworkFamily.youth,
              fallbackIcon: Icons.menu_book_rounded,
              cacheWidth: 960,
              preferPhysicalLeftTextZone: true,
            ),
          ArtworkFamily.feminine => const ResolvedArtwork(
              assetPath: commonHeroWideAsset,
              aspectRatio: 16 / 9,
              alignment: Alignment(0.45, -0.25),
              family: ArtworkFamily.feminine,
              fallbackIcon: Icons.auto_stories_rounded,
              cacheWidth: 960,
            ),
          ArtworkFamily.neutral => const ResolvedArtwork(
              assetPath: CyberelleAssets.learningFundamentals,
              aspectRatio: 1,
              alignment: Alignment.center,
              family: ArtworkFamily.neutral,
              fallbackIcon: Icons.school_rounded,
              cacheWidth: 384,
            ),
        },
      ArtworkPlacement.themeStudioPreview => switch (effectiveFamily) {
          ArtworkFamily.youth => const ResolvedArtwork(
              assetPath: CyberelleAssets.youthWideHero,
              aspectRatio: 16 / 9,
              alignment: Alignment(0.55, -0.32),
              family: ArtworkFamily.youth,
              fallbackIcon: Icons.palette_rounded,
              cacheWidth: 640,
              preferPhysicalLeftTextZone: true,
            ),
          ArtworkFamily.feminine => const ResolvedArtwork(
              assetPath: commonHeroWideAsset,
              aspectRatio: 16 / 9,
              alignment: Alignment(0.45, -0.25),
              family: ArtworkFamily.feminine,
              fallbackIcon: Icons.auto_awesome_rounded,
              cacheWidth: 640,
            ),
          ArtworkFamily.neutral => const ResolvedArtwork(
              assetPath: CyberelleAssets.learningFundamentals,
              aspectRatio: 1,
              alignment: Alignment.center,
              family: ArtworkFamily.neutral,
              fallbackIcon: Icons.palette_outlined,
              cacheWidth: 384,
            ),
        },
    };
  }
}
