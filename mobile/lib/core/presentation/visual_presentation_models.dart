import 'package:flutter/material.dart';

/// Optional, **temporary RAM-only** visual recommendation input used strictly
/// during the active onboarding session.
///
/// Privacy Guarantee:
/// NEVER persist this enum to SharedPreferences, FlutterSecureStorage,
/// BackupCodec, Firestore, Auth claims, Gemini requests, or logs.
enum OnboardingVisualCue {
  youth,
  feminine,
  manual,
}

/// Editorial artwork family used solely for presentation selection.
///
/// Derived exclusively from the active [CyberelleThemeId] after onboarding —
/// NOT a user identity or gender classification.
enum ArtworkFamily {
  youth,
  feminine,
  neutral,
}

/// Specific screen contexts where adaptive artwork is selectively placed.
enum ArtworkPlacement {
  onboardingWelcome,
  onboardingPersonalizationYouth,
  onboardingPersonalizationFeminine,
  onboardingPersonalizationManual,
  onboardingIntro,
  onboardingCompletion,
  themeStudioPreview,
  homeBanner,
  protectionIntro,
  learningCover,
}

/// Strongly typed artwork resolution returned by `VisualPresentationResolver`.
class ResolvedArtwork {
  const ResolvedArtwork({
    required this.assetPath,
    required this.aspectRatio,
    required this.alignment,
    required this.family,
    required this.fallbackIcon,
    required this.cacheWidth,
    this.preferPhysicalLeftTextZone = false,
    this.isDecorative = true,
  });

  final String assetPath;
  final double aspectRatio;
  final Alignment alignment;
  final ArtworkFamily family;
  final IconData fallbackIcon;
  final int cacheWidth;
  final bool preferPhysicalLeftTextZone;
  final bool isDecorative;
}
