import 'package:flutter/material.dart';

import 'cyberelle_theme_models.dart';
import 'cyberelle_theme_registry.dart';

/// Designer color themes with the signature Instagram-inspired feminine identity.
enum NexaryxSkin {
  instaLight,
  instaDark,
  auroraViolet,
  obsidianGold;

  bool get isLight => this == NexaryxSkin.instaLight;

  static NexaryxSkin fromName(String? raw) {
    return switch (raw) {
      'instaDark' => NexaryxSkin.instaDark,
      'auroraViolet' => NexaryxSkin.auroraViolet,
      'obsidianGold' => NexaryxSkin.obsidianGold,
      'rosePearl' => NexaryxSkin.instaLight,
      'cyberEmerald' => NexaryxSkin.instaDark,
      _ => NexaryxSkin.instaLight,
    };
  }
}

/// Curated Arabic typography personalities bundled 100% offline.
/// English (LTR) always pairs cleanly with Inter.
enum NexaryxFontStyle {
  editorial,
  alexandria,
  tajawal,
  cairo;

  String get displayFamily => switch (this) {
        NexaryxFontStyle.editorial => 'Alexandria',
        NexaryxFontStyle.alexandria => 'Alexandria',
        NexaryxFontStyle.tajawal => 'Tajawal',
        NexaryxFontStyle.cairo => 'Cairo',
      };

  String get bodyFamily => switch (this) {
        NexaryxFontStyle.editorial => 'IBMPlexSansArabic',
        NexaryxFontStyle.alexandria => 'ReadexPro',
        NexaryxFontStyle.tajawal => 'Tajawal',
        NexaryxFontStyle.cairo => 'Cairo',
      };

  String get labelFamily => switch (this) {
        NexaryxFontStyle.editorial => 'Tajawal',
        NexaryxFontStyle.alexandria => 'Tajawal',
        NexaryxFontStyle.tajawal => 'Tajawal',
        NexaryxFontStyle.cairo => 'Cairo',
      };

  static NexaryxFontStyle fromName(String? raw) {
    return switch (raw) {
      'alexandria' => NexaryxFontStyle.alexandria,
      'tajawal' => NexaryxFontStyle.tajawal,
      'cairo' => NexaryxFontStyle.cairo,
      _ => NexaryxFontStyle.editorial,
    };
  }
}

/// Complete design token system (Instagram-inspired feminine cybersecurity palette).
class NexaryxPalette extends ThemeExtension<NexaryxPalette> {
  const NexaryxPalette({
    required this.brightness,
    required this.surface,
    required this.panel,
    required this.text,
    required this.sub,
    required this.line,
    required this.gold,
    required this.goldBright,
    required this.goldDeep,
    required this.accentSecondary,
    required this.warmYellow,
    required this.orange,
    required this.deepPurple,
    required this.lavender,
    required this.glowA,
    required this.glowB,
    required this.onGold,
    required this.track,
    required this.tint,
    required this.stroke,
    required this.essential,
    required this.optional,
    required this.advanced,
    required this.info,
    required this.rose,
  });

  final Brightness brightness;
  final Color surface;
  final Color panel;
  final Color text;
  final Color sub;
  final Color line;
  final Color gold; // Primary brand accent
  final Color goldBright; // Warm gradient highlight
  final Color goldDeep; // Deep gradient anchor
  final Color accentSecondary; // Secondary brand accent
  final Color warmYellow;
  final Color orange;
  final Color deepPurple;
  final Color lavender;
  final Color glowA;
  final Color glowB;
  final Color onGold;
  final Color track;
  final Color tint;
  final Color stroke;
  final Color essential; // Safe / Completed
  final Color optional; // Medium / Warning
  final Color advanced; // High risk / Critical
  final Color info;
  final Color rose;

  /// Signature Instagram-inspired 5-stop gradient.
  List<Color> get brandGradient => const [
        Color(0xFFFEDA75),
        Color(0xFFFA7E1E),
        Color(0xFFD62976),
        Color(0xFF962FBF),
        Color(0xFF4F5BD5),
      ];

  /// Three-stop vibrant action gradient (crisp on buttons & progress rings).
  List<Color> get heroGradient => [goldBright, gold, accentSecondary];

  /// Soft surface highlight gradient for daily tip & welcome cards.
  List<Color> get softGradient => [tint, lavender];

  /// Signature default Light Theme — luminous pearl-rose & Instagram gradient.
  static const instaLight = NexaryxPalette(
    brightness: Brightness.light,
    surface: Color(0xFFFFF9FC),
    panel: Color(0xFFFFFFFF),
    text: Color(0xFF241A2D),
    sub: Color(0xFF82758A),
    line: Color(0xFFEFE3F4),
    gold: Color(0xFFD62976),
    goldBright: Color(0xFFFA7E1E),
    goldDeep: Color(0xFF962FBF),
    accentSecondary: Color(0xFF4F5BD5),
    warmYellow: Color(0xFFFEDA75),
    orange: Color(0xFFFA7E1E),
    deepPurple: Color(0xFF54247A),
    lavender: Color(0xFFEDE5FF),
    glowA: Color(0xFFD62976),
    glowB: Color(0xFF962FBF),
    onGold: Color(0xFFFFFFFF),
    track: Color(0xFFF2E6F7),
    tint: Color(0xFFFCE7F3),
    stroke: Color(0xFFE8D5F2),
    essential: Color(0xFF10B981),
    optional: Color(0xFFFA7E1E),
    advanced: Color(0xFFD62976),
    info: Color(0xFF4F5BD5),
    rose: Color(0xFFF472B6),
  );

  /// Intentional Dark Theme — deep plum-violet with luminous pink & lavender glow.
  static const instaDark = NexaryxPalette(
    brightness: Brightness.dark,
    surface: Color(0xFF11091D),
    panel: Color(0xFF1C112E),
    text: Color(0xFFFAF6FF),
    sub: Color(0xFFB7A7C9),
    line: Color(0xFF32214B),
    gold: Color(0xFFF472B6),
    goldBright: Color(0xFFFEDA75),
    goldDeep: Color(0xFF962FBF),
    accentSecondary: Color(0xFF818CF8),
    warmYellow: Color(0xFFFEDA75),
    orange: Color(0xFFFA7E1E),
    deepPurple: Color(0xFFE9D5FF),
    lavender: Color(0xFF25173D),
    glowA: Color(0xFFD62976),
    glowB: Color(0xFF4F5BD5),
    onGold: Color(0xFF1D0A29),
    track: Color(0xFF2E1E47),
    tint: Color(0xFF2B1942),
    stroke: Color(0xFF462D69),
    essential: Color(0xFF34D399),
    optional: Color(0xFFFBBF24),
    advanced: Color(0xFFFB7185),
    info: Color(0xFF818CF8),
    rose: Color(0xFFF472B6),
  );

  /// Bonus moody indigo & electric lavender skin.
  static const auroraViolet = NexaryxPalette(
    brightness: Brightness.dark,
    surface: Color(0xFF0B0918),
    panel: Color(0xFF16122B),
    text: Color(0xFFF7F4FF),
    sub: Color(0xFFB4ACCE),
    line: Color(0xFF2E2650),
    gold: Color(0xFFB794F4),
    goldBright: Color(0xFFDCC7FF),
    goldDeep: Color(0xFF8B5CF6),
    accentSecondary: Color(0xFFF472B6),
    warmYellow: Color(0xFFFEDA75),
    orange: Color(0xFFFA7E1E),
    deepPurple: Color(0xFFEDE5FF),
    lavender: Color(0xFF221A40),
    glowA: Color(0xFF8B5CF6),
    glowB: Color(0xFFEC4899),
    onGold: Color(0xFF140826),
    track: Color(0xFF2C244A),
    tint: Color(0xFF21183D),
    stroke: Color(0xFF4D3B7D),
    essential: Color(0xFF34D399),
    optional: Color(0xFFFBBF24),
    advanced: Color(0xFFFB7185),
    info: Color(0xFF60A5FA),
    rose: Color(0xFFF472B6),
  );

  /// Bonus classic luxury obsidian & champagne gold skin.
  static const obsidianGold = NexaryxPalette(
    brightness: Brightness.dark,
    surface: Color(0xFF09090D),
    panel: Color(0xFF14141A),
    text: Color(0xFFF6F4EF),
    sub: Color(0xFFABA9B2),
    line: Color(0xFF2B2A32),
    gold: Color(0xFFF2C97D),
    goldBright: Color(0xFFFFE4A8),
    goldDeep: Color(0xFFD99B38),
    accentSecondary: Color(0xFFE8A56E),
    warmYellow: Color(0xFFFEDA75),
    orange: Color(0xFFFA7E1E),
    deepPurple: Color(0xFFF6E3BA),
    lavender: Color(0xFF1F1A12),
    glowA: Color(0xFFD99B38),
    glowB: Color(0xFF9F6E24),
    onGold: Color(0xFF171104),
    track: Color(0xFF2E2D36),
    tint: Color(0xFF221D15),
    stroke: Color(0xFF4F3E23),
    essential: Color(0xFF4ADE80),
    optional: Color(0xFFFBBF24),
    advanced: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
    rose: Color(0xFFFB7185),
  );

  static const light = instaLight;
  static const dark = instaDark;

  static NexaryxPalette forThemeId(CyberelleThemeId id) =>
      CyberelleThemeRegistry.byId(id).palette;

  static NexaryxPalette forSkin(NexaryxSkin skin) {
    return switch (skin) {
      NexaryxSkin.instaLight => instaLight,
      NexaryxSkin.instaDark => instaDark,
      NexaryxSkin.auroraViolet => auroraViolet,
      NexaryxSkin.obsidianGold => obsidianGold,
    };
  }

  static NexaryxPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<NexaryxPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? instaDark : instaLight;
  }

  Color toneColor(String tone) {
    return switch (tone) {
      'gold' => gold,
      'green' => essential,
      'blue' => info,
      'rose' => rose,
      _ => text,
    };
  }

  /// Harmonious Instagram-family duotone gradients for each of the 12 categories.
  List<Color> sectionGradient(String slug) {
    return switch (slug) {
      'authentication' => const [Color(0xFFFA7E1E), Color(0xFFFEDA75)],
      'web-browsing' => const [Color(0xFF4F5BD5), Color(0xFF818CF8)],
      'email' => const [Color(0xFFD62976), Color(0xFFF472B6)],
      'messaging' => const [Color(0xFF10B981), Color(0xFF34D399)],
      'social-media' => const [Color(0xFF962FBF), Color(0xFFD62976)],
      'networks' => const [Color(0xFF0EA5E9), Color(0xFF4F5BD5)],
      'mobile-devices' => const [Color(0xFFFA7E1E), Color(0xFFD62976)],
      'personal-computers' => const [Color(0xFF6366F1), Color(0xFF962FBF)],
      'smart-home' => const [Color(0xFF14B8A6), Color(0xFF4F5BD5)],
      'personal-finance' => const [Color(0xFFF59E0B), Color(0xFFFA7E1E)],
      'human-aspect' => const [Color(0xFFF472B6), Color(0xFF962FBF)],
      'physical-security' => const [Color(0xFF54247A), Color(0xFF962FBF)],
      _ => [gold, accentSecondary],
    };
  }

  @override
  NexaryxPalette copyWith({
    Brightness? brightness,
    Color? surface,
    Color? panel,
    Color? text,
    Color? sub,
    Color? line,
    Color? gold,
    Color? goldBright,
    Color? goldDeep,
    Color? accentSecondary,
    Color? warmYellow,
    Color? orange,
    Color? deepPurple,
    Color? lavender,
    Color? glowA,
    Color? glowB,
    Color? onGold,
    Color? track,
    Color? tint,
    Color? stroke,
    Color? essential,
    Color? optional,
    Color? advanced,
    Color? info,
    Color? rose,
  }) {
    return NexaryxPalette(
      brightness: brightness ?? this.brightness,
      surface: surface ?? this.surface,
      panel: panel ?? this.panel,
      text: text ?? this.text,
      sub: sub ?? this.sub,
      line: line ?? this.line,
      gold: gold ?? this.gold,
      goldBright: goldBright ?? this.goldBright,
      goldDeep: goldDeep ?? this.goldDeep,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      warmYellow: warmYellow ?? this.warmYellow,
      orange: orange ?? this.orange,
      deepPurple: deepPurple ?? this.deepPurple,
      lavender: lavender ?? this.lavender,
      glowA: glowA ?? this.glowA,
      glowB: glowB ?? this.glowB,
      onGold: onGold ?? this.onGold,
      track: track ?? this.track,
      tint: tint ?? this.tint,
      stroke: stroke ?? this.stroke,
      essential: essential ?? this.essential,
      optional: optional ?? this.optional,
      advanced: advanced ?? this.advanced,
      info: info ?? this.info,
      rose: rose ?? this.rose,
    );
  }

  @override
  NexaryxPalette lerp(ThemeExtension<NexaryxPalette>? other, double t) {
    if (other is! NexaryxPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return NexaryxPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      surface: l(surface, other.surface),
      panel: l(panel, other.panel),
      text: l(text, other.text),
      sub: l(sub, other.sub),
      line: l(line, other.line),
      gold: l(gold, other.gold),
      goldBright: l(goldBright, other.goldBright),
      goldDeep: l(goldDeep, other.goldDeep),
      accentSecondary: l(accentSecondary, other.accentSecondary),
      warmYellow: l(warmYellow, other.warmYellow),
      orange: l(orange, other.orange),
      deepPurple: l(deepPurple, other.deepPurple),
      lavender: l(lavender, other.lavender),
      glowA: l(glowA, other.glowA),
      glowB: l(glowB, other.glowB),
      onGold: l(onGold, other.onGold),
      track: l(track, other.track),
      tint: l(tint, other.tint),
      stroke: l(stroke, other.stroke),
      essential: l(essential, other.essential),
      optional: l(optional, other.optional),
      advanced: l(advanced, other.advanced),
      info: l(info, other.info),
      rose: l(rose, other.rose),
    );
  }
}
