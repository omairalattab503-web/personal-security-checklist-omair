import 'package:flutter/material.dart';

import 'cyberelle_theme_models.dart';
import 'cyberelle_theme_registry.dart';
import 'nexaryx_colors.dart';

class NexaryxTheme {
  static const defaultDisplayFont = 'Alexandria';
  static const defaultBodyFont = 'IBMPlexSansArabic';
  static const defaultLabelFont = 'Tajawal';
  static const englishFont = 'Inter';
  static const monoFamily = 'JetBrainsMono';
  static const List<String> fontFallback = [
    defaultBodyFont,
    'ReadexPro',
    'Cairo',
    defaultLabelFont,
    englishFont,
  ];

  static String displayFontOf(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.fontFamily ?? defaultDisplayFont;
  }

  static String bodyFontOf(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.fontFamily ?? defaultBodyFont;
  }

  static String labelFontOf(BuildContext context) {
    return Theme.of(context).textTheme.labelMedium?.fontFamily ?? defaultLabelFont;
  }

  /// Legacy-compatible entry point delegating to [buildForId].
  static ThemeData build(
    NexaryxSkin skin, {
    bool isAr = true,
    NexaryxFontStyle fontStyle = NexaryxFontStyle.editorial,
  }) {
    return buildForId(
      CyberelleThemeRegistry.fromSkin(skin),
      isAr: isAr,
      fontStyle: fontStyle,
    );
  }

  /// Builds a complete Material 3 [ThemeData] for any of the 20 curated themes
  /// with both [NexaryxPalette] and [CyberelleSurfaceTokens] attached.
  static ThemeData buildForId(
    CyberelleThemeId id, {
    bool isAr = true,
    NexaryxFontStyle fontStyle = NexaryxFontStyle.editorial,
  }) {
    final def = CyberelleThemeRegistry.byId(id);
    final p = def.palette;
    final t = def.surfaceTokens;
    final displayFont = isAr ? fontStyle.displayFamily : englishFont;
    final bodyFont = isAr ? fontStyle.bodyFamily : englishFont;
    final labelFont = isAr ? fontStyle.labelFamily : englishFont;

    final colorScheme = ColorScheme(
      brightness: p.brightness,
      primary: p.gold,
      onPrimary: t.onPrimary,
      secondary: p.accentSecondary,
      onSecondary: t.onSecondary,
      error: p.advanced,
      onError: t.onError,
      surface: p.surface,
      onSurface: p.text,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.panel,
      surfaceContainer: t.elevatedSurface,
      surfaceContainerHigh: Color.alphaBlend(p.gold.withValues(alpha: 0.05), p.panel),
      surfaceContainerHighest: p.track,
      onSurfaceVariant: p.sub,
      outline: p.line,
      outlineVariant: p.line,
    );

    final baseText = Typography.material2021(platform: TargetPlatform.android)
        .englishLike
        .apply(
          fontFamily: bodyFont,
          fontFamilyFallback: fontFallback,
          bodyColor: p.text,
          displayColor: p.text,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.surface,
      fontFamily: bodyFont,
      fontFamilyFallback: fontFallback,
      extensions: [p, t],
      textTheme: baseText.copyWith(
        displayLarge: baseText.displayLarge?.copyWith(fontFamily: displayFont, fontWeight: FontWeight.w800, height: 1.2),
        displayMedium: baseText.displayMedium?.copyWith(fontFamily: displayFont, fontWeight: FontWeight.w800, height: 1.22),
        displaySmall: baseText.displaySmall?.copyWith(fontFamily: displayFont, fontWeight: FontWeight.w800, height: 1.24),
        headlineLarge: baseText.headlineLarge?.copyWith(fontFamily: displayFont, fontWeight: FontWeight.w800, height: 1.25),
        headlineMedium: baseText.headlineMedium?.copyWith(fontFamily: displayFont, fontWeight: FontWeight.w800, height: 1.28),
        headlineSmall: baseText.headlineSmall?.copyWith(fontFamily: displayFont, fontSize: 24, fontWeight: FontWeight.w800, height: 1.28),
        titleLarge: baseText.titleLarge?.copyWith(fontFamily: displayFont, fontSize: 19.5, fontWeight: FontWeight.w700, height: 1.35),
        titleMedium: baseText.titleMedium?.copyWith(fontFamily: displayFont, fontSize: 16, fontWeight: FontWeight.w700, height: 1.38),
        titleSmall: baseText.titleSmall?.copyWith(fontFamily: displayFont, fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.38),
        labelLarge: baseText.labelLarge?.copyWith(fontFamily: labelFont, fontWeight: FontWeight.w700),
        labelMedium: baseText.labelMedium?.copyWith(fontFamily: labelFont, fontWeight: FontWeight.w600),
        labelSmall: baseText.labelSmall?.copyWith(fontFamily: labelFont, fontWeight: FontWeight.w600),
        bodyLarge: baseText.bodyLarge?.copyWith(fontFamily: bodyFont, height: 1.72),
        bodyMedium: baseText.bodyMedium?.copyWith(fontFamily: bodyFont, height: 1.68),
        bodySmall: baseText.bodySmall?.copyWith(fontFamily: bodyFont, color: p.sub, height: 1.55),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: t.systemOverlayStyle,
        shape: Border(bottom: BorderSide(color: p.line.withValues(alpha: 0.75))),
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fontFallback,
          fontSize: 18.5,
          fontWeight: FontWeight.w800,
          color: p.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.panel,
        hintStyle: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: fontFallback,
          color: p.sub,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.gold, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.panel,
        selectedColor: p.tint,
        side: BorderSide(color: p.line),
        checkmarkColor: p.gold,
        labelStyle: TextStyle(
          fontFamily: labelFont,
          fontFamilyFallback: fontFallback,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: p.text,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: p.line),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(color: p.sub.withValues(alpha: 0.7), width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? t.onPrimary : p.sub;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? p.gold : p.track;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.gold,
        linearTrackColor: p.track,
        circularTrackColor: p.track,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.gold,
          foregroundColor: t.onPrimary,
          textStyle: TextStyle(
            fontFamily: labelFont,
            fontFamilyFallback: fontFallback,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.stroke),
          backgroundColor: p.panel,
          textStyle: TextStyle(
            fontFamily: labelFont,
            fontFamilyFallback: fontFallback,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: labelFont,
          fontFamilyFallback: fontFallback,
          color: t.onInverseSurface,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.stroke.withValues(alpha: 0.6)),
        ),
      ),
    );
  }
}
