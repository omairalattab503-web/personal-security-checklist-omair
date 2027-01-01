import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nexaryx_colors.dart';

/// All 20 curated CYBERELLE themes across 5 collections (8 Light · 12 Dark).
///
/// The first four entries (`instaLight`, `instaDark`, `auroraViolet`,
/// `obsidianGold`) are the preserved CYBERELLE Originals.
enum CyberelleThemeId {
  // Collection 1 — CYBERELLE Originals (1 Light, 3 Dark)
  instaLight,
  instaDark,
  auroraViolet,
  obsidianGold,

  // Collection 2 — Seasonal Collection (3 Light, 1 Dark)
  springBlossom,
  summerBreeze,
  autumnAmber,
  winterFrost,

  // Collection 3 — Nature & Atmosphere (1 Light, 3 Dark)
  rainyNight,
  goldenSunset,
  emeraldForest,
  moonlight,

  // Collection 4 — Cultural & Occasion (2 Light, 2 Dark)
  ramadanSerenity,
  eidElegance,
  newYear,
  yemeniHeritage,

  // Collection 5 — Cyber Edition (1 Light, 3 Dark)
  cyberMatrix,
  quantumBlue,
  neonCyberpunk,
  pearlPlatinum;

  bool get isOriginal =>
      this == instaLight ||
      this == instaDark ||
      this == auroraViolet ||
      this == obsidianGold;
}

/// Five thematic collections powering the Premium Theme Studio filters.
enum ThemeCollection {
  originals,
  seasonal,
  natureAtmosphere,
  culturalOccasion,
  cyberEdition;
}

/// Pure-Dart WCAG 2.1 relative-luminance & contrast-ratio utility.
class ThemeContrast {
  const ThemeContrast._();

  static double _channelToLinear(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  /// WCAG 2.1 relative luminance (`0.0` black → `1.0` white).
  static double relativeLuminance(Color color) {
    final r = _channelToLinear(color.r);
    final g = _channelToLinear(color.g);
    final b = _channelToLinear(color.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// WCAG 2.1 contrast ratio between [foreground] and [background] (`1.0`–`21.0`).
  static double contrastRatio(Color foreground, Color background) {
    final l1 = relativeLuminance(foreground);
    final l2 = relativeLuminance(background);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Selects whichever candidate ([dark] or [light]) yields higher WCAG contrast on [background].
  static Color bestOnColor(
    Color background, {
    Color light = const Color(0xFFFFFFFF),
    Color dark = const Color(0xFF111118),
  }) {
    final cLight = contrastRatio(light, background);
    final cDark = contrastRatio(dark, background);
    return cDark >= cLight ? dark : light;
  }
}

/// Extended semantic UI, surface, control, atmospheric, and system-chrome tokens
/// accompanying [NexaryxPalette]. Keeps original palette hex definitions
/// untouched while making every theme visually complete.
class CyberelleSurfaceTokens extends ThemeExtension<CyberelleSurfaceTokens> {
  const CyberelleSurfaceTokens({
    required this.elevatedSurface,
    required this.screenBackdropStart,
    required this.screenBackdropEnd,
    required this.cardAccentStart,
    required this.cardAccentEnd,
    required this.toggleActiveGradient,
    required this.toggleOffTrack,
    required this.toggleOffBorder,
    required this.toggleGlow,
    required this.onPrimary,
    required this.onSecondary,
    required this.onError,
    required this.onSuccess,
    required this.onAccentSurface,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.dockActiveForeground,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.shieldOuterGradient,
    required this.shieldMedallionStart,
    required this.shieldMedallionEnd,
    required this.ambientOrbA,
    required this.ambientOrbB,
    required this.shadowColor,
    required this.statusBarIconBrightness,
    required this.statusBarBrightness,
    required this.systemNavigationBarColor,
    required this.systemNavigationBarDividerColor,
    required this.systemNavigationBarIconBrightness,
  });

  final Color elevatedSurface;
  final Color screenBackdropStart;
  final Color screenBackdropEnd;
  final Color cardAccentStart;
  final Color cardAccentEnd;
  final List<Color> toggleActiveGradient;
  final Color toggleOffTrack;
  final Color toggleOffBorder;
  final Color toggleGlow;
  final Color onPrimary;
  final Color onSecondary;
  final Color onError;
  final Color onSuccess;
  final Color onAccentSurface;
  final Color inverseSurface;
  final Color onInverseSurface;
  final Color dockActiveForeground;
  final Color badgeBackground;
  final Color badgeForeground;
  final List<Color> shieldOuterGradient;
  final Color shieldMedallionStart;
  final Color shieldMedallionEnd;
  final Color ambientOrbA;
  final Color ambientOrbB;
  final Color shadowColor;
  final Brightness statusBarIconBrightness;
  final Brightness statusBarBrightness;
  final Color systemNavigationBarColor;
  final Color systemNavigationBarDividerColor;
  final Brightness systemNavigationBarIconBrightness;

  /// Resolved platform status-bar & navigation-bar chrome for this theme.
  SystemUiOverlayStyle get systemOverlayStyle => SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: statusBarIconBrightness,
        statusBarBrightness: statusBarBrightness,
        systemNavigationBarColor: systemNavigationBarColor,
        systemNavigationBarDividerColor: systemNavigationBarDividerColor,
        systemNavigationBarIconBrightness: systemNavigationBarIconBrightness,
      );

  static CyberelleSurfaceTokens of(BuildContext context) {
    final ext = Theme.of(context).extension<CyberelleSurfaceTokens>();
    if (ext != null) return ext;
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    return CyberelleSurfaceTokens(
      elevatedSurface: p.panel,
      screenBackdropStart: p.surface,
      screenBackdropEnd: p.lavender,
      cardAccentStart: p.tint,
      cardAccentEnd: p.panel,
      toggleActiveGradient: [p.gold, p.goldDeep, p.accentSecondary],
      toggleOffTrack: p.track,
      toggleOffBorder: p.stroke,
      toggleGlow: p.gold,
      onPrimary: p.onGold,
      onSecondary: ThemeContrast.bestOnColor(p.accentSecondary),
      onError: ThemeContrast.bestOnColor(p.advanced),
      onSuccess: ThemeContrast.bestOnColor(p.essential),
      onAccentSurface: p.onGold,
      inverseSurface: isDark ? p.panel : p.text,
      onInverseSurface: isDark ? p.text : p.surface,
      dockActiveForeground: p.onGold,
      badgeBackground: p.tint,
      badgeForeground: p.gold,
      shieldOuterGradient: p.heroGradient,
      shieldMedallionStart: isDark ? p.panel : Colors.white,
      shieldMedallionEnd: p.lavender,
      ambientOrbA: p.glowA,
      ambientOrbB: p.glowB,
      shadowColor: p.glowA,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: p.brightness,
      systemNavigationBarColor: p.surface,
      systemNavigationBarDividerColor: p.line,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );
  }

  static List<Color> _lerpColorList(List<Color> a, List<Color> b, double t) {
    if (a.length == b.length) {
      return [
        for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t) ?? a[i],
      ];
    }
    return t < 0.5 ? a : b;
  }

  @override
  CyberelleSurfaceTokens copyWith({
    Color? elevatedSurface,
    Color? screenBackdropStart,
    Color? screenBackdropEnd,
    Color? cardAccentStart,
    Color? cardAccentEnd,
    List<Color>? toggleActiveGradient,
    Color? toggleOffTrack,
    Color? toggleOffBorder,
    Color? toggleGlow,
    Color? onPrimary,
    Color? onSecondary,
    Color? onError,
    Color? onSuccess,
    Color? onAccentSurface,
    Color? inverseSurface,
    Color? onInverseSurface,
    Color? dockActiveForeground,
    Color? badgeBackground,
    Color? badgeForeground,
    List<Color>? shieldOuterGradient,
    Color? shieldMedallionStart,
    Color? shieldMedallionEnd,
    Color? ambientOrbA,
    Color? ambientOrbB,
    Color? shadowColor,
    Brightness? statusBarIconBrightness,
    Brightness? statusBarBrightness,
    Color? systemNavigationBarColor,
    Color? systemNavigationBarDividerColor,
    Brightness? systemNavigationBarIconBrightness,
  }) {
    return CyberelleSurfaceTokens(
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      screenBackdropStart: screenBackdropStart ?? this.screenBackdropStart,
      screenBackdropEnd: screenBackdropEnd ?? this.screenBackdropEnd,
      cardAccentStart: cardAccentStart ?? this.cardAccentStart,
      cardAccentEnd: cardAccentEnd ?? this.cardAccentEnd,
      toggleActiveGradient: toggleActiveGradient ?? this.toggleActiveGradient,
      toggleOffTrack: toggleOffTrack ?? this.toggleOffTrack,
      toggleOffBorder: toggleOffBorder ?? this.toggleOffBorder,
      toggleGlow: toggleGlow ?? this.toggleGlow,
      onPrimary: onPrimary ?? this.onPrimary,
      onSecondary: onSecondary ?? this.onSecondary,
      onError: onError ?? this.onError,
      onSuccess: onSuccess ?? this.onSuccess,
      onAccentSurface: onAccentSurface ?? this.onAccentSurface,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      onInverseSurface: onInverseSurface ?? this.onInverseSurface,
      dockActiveForeground: dockActiveForeground ?? this.dockActiveForeground,
      badgeBackground: badgeBackground ?? this.badgeBackground,
      badgeForeground: badgeForeground ?? this.badgeForeground,
      shieldOuterGradient: shieldOuterGradient ?? this.shieldOuterGradient,
      shieldMedallionStart: shieldMedallionStart ?? this.shieldMedallionStart,
      shieldMedallionEnd: shieldMedallionEnd ?? this.shieldMedallionEnd,
      ambientOrbA: ambientOrbA ?? this.ambientOrbA,
      ambientOrbB: ambientOrbB ?? this.ambientOrbB,
      shadowColor: shadowColor ?? this.shadowColor,
      statusBarIconBrightness:
          statusBarIconBrightness ?? this.statusBarIconBrightness,
      statusBarBrightness: statusBarBrightness ?? this.statusBarBrightness,
      systemNavigationBarColor:
          systemNavigationBarColor ?? this.systemNavigationBarColor,
      systemNavigationBarDividerColor:
          systemNavigationBarDividerColor ?? this.systemNavigationBarDividerColor,
      systemNavigationBarIconBrightness: systemNavigationBarIconBrightness ??
          this.systemNavigationBarIconBrightness,
    );
  }

  @override
  CyberelleSurfaceTokens lerp(
    ThemeExtension<CyberelleSurfaceTokens>? other,
    double t,
  ) {
    if (other is! CyberelleSurfaceTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return CyberelleSurfaceTokens(
      elevatedSurface: l(elevatedSurface, other.elevatedSurface),
      screenBackdropStart: l(screenBackdropStart, other.screenBackdropStart),
      screenBackdropEnd: l(screenBackdropEnd, other.screenBackdropEnd),
      cardAccentStart: l(cardAccentStart, other.cardAccentStart),
      cardAccentEnd: l(cardAccentEnd, other.cardAccentEnd),
      toggleActiveGradient:
          _lerpColorList(toggleActiveGradient, other.toggleActiveGradient, t),
      toggleOffTrack: l(toggleOffTrack, other.toggleOffTrack),
      toggleOffBorder: l(toggleOffBorder, other.toggleOffBorder),
      toggleGlow: l(toggleGlow, other.toggleGlow),
      onPrimary: l(onPrimary, other.onPrimary),
      onSecondary: l(onSecondary, other.onSecondary),
      onError: l(onError, other.onError),
      onSuccess: l(onSuccess, other.onSuccess),
      onAccentSurface: l(onAccentSurface, other.onAccentSurface),
      inverseSurface: l(inverseSurface, other.inverseSurface),
      onInverseSurface: l(onInverseSurface, other.onInverseSurface),
      dockActiveForeground: l(dockActiveForeground, other.dockActiveForeground),
      badgeBackground: l(badgeBackground, other.badgeBackground),
      badgeForeground: l(badgeForeground, other.badgeForeground),
      shieldOuterGradient:
          _lerpColorList(shieldOuterGradient, other.shieldOuterGradient, t),
      shieldMedallionStart:
          l(shieldMedallionStart, other.shieldMedallionStart),
      shieldMedallionEnd: l(shieldMedallionEnd, other.shieldMedallionEnd),
      ambientOrbA: l(ambientOrbA, other.ambientOrbA),
      ambientOrbB: l(ambientOrbB, other.ambientOrbB),
      shadowColor: l(shadowColor, other.shadowColor),
      statusBarIconBrightness: t < 0.5
          ? statusBarIconBrightness
          : other.statusBarIconBrightness,
      statusBarBrightness:
          t < 0.5 ? statusBarBrightness : other.statusBarBrightness,
      systemNavigationBarColor:
          l(systemNavigationBarColor, other.systemNavigationBarColor),
      systemNavigationBarDividerColor: l(
        systemNavigationBarDividerColor,
        other.systemNavigationBarDividerColor,
      ),
      systemNavigationBarIconBrightness: t < 0.5
          ? systemNavigationBarIconBrightness
          : other.systemNavigationBarIconBrightness,
    );
  }
}

/// Complete declarative theme definition registered in `CyberelleThemeRegistry`.
class CyberelleThemeDefinition {
  const CyberelleThemeDefinition({
    required this.id,
    required this.collection,
    required this.brightness,
    required this.isOriginal,
    required this.nameAr,
    required this.nameEn,
    required this.taglineAr,
    required this.taglineEn,
    required this.palette,
    required this.surfaceTokens,
    required this.previewSwatches,
  });

  final CyberelleThemeId id;
  final ThemeCollection collection;
  final Brightness brightness;
  final bool isOriginal;
  final String nameAr;
  final String nameEn;
  final String taglineAr;
  final String taglineEn;
  final NexaryxPalette palette;
  final CyberelleSurfaceTokens surfaceTokens;
  final List<Color> previewSwatches;

  bool get isLight => brightness == Brightness.light;
  bool get isDark => brightness == Brightness.dark;
  String name(bool isAr) => isAr ? nameAr : nameEn;
  String tagline(bool isAr) => isAr ? taglineAr : taglineEn;
}
