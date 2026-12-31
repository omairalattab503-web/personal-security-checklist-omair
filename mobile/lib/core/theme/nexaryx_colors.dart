import 'package:flutter/material.dart';

/// Designer color skins appealing to both young women and young men.
enum NexaryxSkin {
  obsidianGold,
  auroraViolet,
  rosePearl,
  cyberEmerald;

  bool get isLight => this == NexaryxSkin.rosePearl;

  static NexaryxSkin fromName(String? raw) {
    return switch (raw) {
      'auroraViolet' => NexaryxSkin.auroraViolet,
      'rosePearl' => NexaryxSkin.rosePearl,
      'cyberEmerald' => NexaryxSkin.cyberEmerald,
      _ => NexaryxSkin.obsidianGold,
    };
  }
}

/// Curated Arabic + Latin typography personalities bundled 100% offline.
enum NexaryxFontStyle {
  alexandria,
  cairo,
  tajawal,
  editorial;

  String get displayFamily => switch (this) {
        NexaryxFontStyle.alexandria => 'Alexandria',
        NexaryxFontStyle.cairo => 'Cairo',
        NexaryxFontStyle.tajawal => 'Tajawal',
        NexaryxFontStyle.editorial => 'Alexandria',
      };

  String get bodyFamily => switch (this) {
        NexaryxFontStyle.alexandria => 'ReadexPro',
        NexaryxFontStyle.cairo => 'Cairo',
        NexaryxFontStyle.tajawal => 'Tajawal',
        NexaryxFontStyle.editorial => 'IBMPlexSansArabic',
      };

  static NexaryxFontStyle fromName(String? raw) {
    return switch (raw) {
      'cairo' => NexaryxFontStyle.cairo,
      'tajawal' => NexaryxFontStyle.tajawal,
      'editorial' => NexaryxFontStyle.editorial,
      _ => NexaryxFontStyle.alexandria,
    };
  }
}

/// Animated ThemeExtension holding every color, gradient, and glow token.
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
  final Color gold;
  final Color goldBright;
  final Color goldDeep;
  final Color accentSecondary;
  final Color glowA;
  final Color glowB;
  final Color onGold;
  final Color track;
  final Color tint;
  final Color stroke;
  final Color essential;
  final Color optional;
  final Color advanced;
  final Color info;
  final Color rose;

  List<Color> get heroGradient => [goldBright, gold, accentSecondary];

  /// Classic luxury dark gold & obsidian.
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

  /// Trendy midnight indigo with electric lavender & magenta-rose aurora.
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

  /// Chic luminous pearl-blush light theme with rose-gold & warm champagne.
  static const rosePearl = NexaryxPalette(
    brightness: Brightness.light,
    surface: Color(0xFFFFF9FB),
    panel: Color(0xFFFFFFFF),
    text: Color(0xFF231820),
    sub: Color(0xFF705D69),
    line: Color(0xFFF0DDE6),
    gold: Color(0xFFD9468F),
    goldBright: Color(0xFFF472B6),
    goldDeep: Color(0xFFBE185D),
    accentSecondary: Color(0xFFF59E0B),
    glowA: Color(0xFFF9A8D4),
    glowB: Color(0xFFFDE68A),
    onGold: Color(0xFFFFFFFF),
    track: Color(0xFFF2E2EA),
    tint: Color(0xFFFFF0F6),
    stroke: Color(0xFFF3C6DB),
    essential: Color(0xFF059669),
    optional: Color(0xFFD97706),
    advanced: Color(0xFFE11D48),
    info: Color(0xFF2563EB),
    rose: Color(0xFFDB2777),
  );

  /// Crisp futuristic deep slate-teal with emerald-mint & sky cyan glow.
  static const cyberEmerald = NexaryxPalette(
    brightness: Brightness.dark,
    surface: Color(0xFF061214),
    panel: Color(0xFF0F2024),
    text: Color(0xFFF0FDFA),
    sub: Color(0xFF9AC0C4),
    line: Color(0xFF1F3B40),
    gold: Color(0xFF2DD4BF),
    goldBright: Color(0xFF99F6E4),
    goldDeep: Color(0xFF0D9488),
    accentSecondary: Color(0xFF38BDF8),
    glowA: Color(0xFF14B8A6),
    glowB: Color(0xFF0EA5E9),
    onGold: Color(0xFF031A19),
    track: Color(0xFF1D353A),
    tint: Color(0xFF0F292D),
    stroke: Color(0xFF23565C),
    essential: Color(0xFF4ADE80),
    optional: Color(0xFFFBBF24),
    advanced: Color(0xFFFB7185),
    info: Color(0xFF38BDF8),
    rose: Color(0xFFFB7185),
  );

  // Backwards-compatible aliases
  static const dark = obsidianGold;
  static const light = rosePearl;

  static NexaryxPalette forSkin(NexaryxSkin skin) {
    return switch (skin) {
      NexaryxSkin.obsidianGold => obsidianGold,
      NexaryxSkin.auroraViolet => auroraViolet,
      NexaryxSkin.rosePearl => rosePearl,
      NexaryxSkin.cyberEmerald => cyberEmerald,
    };
  }

  static NexaryxPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<NexaryxPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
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

  /// Tasteful duotone gradient pair for each of the 12 security sections.
  List<Color> sectionGradient(String slug) {
    return switch (slug) {
      'authentication' => const [Color(0xFFF59E0B), Color(0xFFFCD34D)],
      'web-browsing' => const [Color(0xFF0EA5E9), Color(0xFF6366F1)],
      'email' => const [Color(0xFFEC4899), Color(0xFFF472B6)],
      'messaging' => const [Color(0xFF10B981), Color(0xFF34D399)],
      'social-media' => const [Color(0xFF8B5CF6), Color(0xFFD946EF)],
      'networks' => const [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      'mobile-devices' => const [Color(0xFFF97316), Color(0xFFFB7185)],
      'personal-computers' => const [Color(0xFF6366F1), Color(0xFF38BDF8)],
      'smart-home' => const [Color(0xFF14B8A6), Color(0xFF2DD4BF)],
      'personal-finance' => const [Color(0xFFEAB308), Color(0xFFF59E0B)],
      'human-aspect' => const [Color(0xFFF43F5E), Color(0xFFEC4899)],
      'physical-security' => const [Color(0xFF64748B), Color(0xFF94A3B8)],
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
