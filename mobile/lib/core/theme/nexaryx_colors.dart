import 'package:flutter/material.dart';

/// Exact NEXARYX brand palette mirrored from `web/src/styles/global.css`.
class NexaryxPalette {
  const NexaryxPalette({
    required this.surface,
    required this.panel,
    required this.text,
    required this.sub,
    required this.line,
    required this.gold,
    required this.goldBright,
    required this.goldDeep,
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

  final Color surface;
  final Color panel;
  final Color text;
  final Color sub;
  final Color line;
  final Color gold;
  final Color goldBright;
  final Color goldDeep;
  final Color onGold;
  final Color track;
  final Color tint;
  final Color stroke;
  final Color essential;
  final Color optional;
  final Color advanced;
  final Color info;
  final Color rose;

  static const dark = NexaryxPalette(
    surface: Color(0xFF0B0B0C),
    panel: Color(0xFF151517),
    text: Color(0xFFF5F3EF),
    sub: Color(0xFFAAA9AE),
    line: Color(0xFF2A2A2D),
    gold: Color(0xFFEDC77B),
    goldBright: Color(0xFFF9DC98),
    goldDeep: Color(0xFFDFAF59),
    onGold: Color(0xFF171104),
    track: Color(0xFF333336),
    tint: Color(0xFF221E17),
    stroke: Color(0xFF493A23),
    essential: Color(0xFF4ADE80),
    optional: Color(0xFFFBBF24),
    advanced: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
    rose: Color(0xFFFB7185),
  );

  static const light = NexaryxPalette(
    surface: Color(0xFFFAF9F6),
    panel: Color(0xFFFFFFFF),
    text: Color(0xFF1A1917),
    sub: Color(0xFF625F58),
    line: Color(0xFFE2DED6),
    gold: Color(0xFF895A0B),
    goldBright: Color(0xFFAB7419),
    goldDeep: Color(0xFF644215),
    onGold: Color(0xFFFFFFFF),
    track: Color(0xFFE8E4DB),
    tint: Color(0xFFFBF3E3),
    stroke: Color(0xFFE5D6B9),
    essential: Color(0xFF15803D),
    optional: Color(0xFFB45309),
    advanced: Color(0xFFB91C1C),
    info: Color(0xFF1D4ED8),
    rose: Color(0xFFBE123C),
  );

  static NexaryxPalette of(BuildContext context) {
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
}
