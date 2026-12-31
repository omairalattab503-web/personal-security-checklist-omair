import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nexaryx_colors.dart';

class NexaryxTheme {
  static const defaultDisplayFont = 'Alexandria';
  static const defaultBodyFont = 'IBMPlexSansArabic';
  static const defaultLabelFont = 'Tajawal';
  static const englishFont = 'Inter';
  static const monoFamily = 'JetBrainsMono';

  static String displayFontOf(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.fontFamily ?? defaultDisplayFont;
  }

  static String bodyFontOf(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.fontFamily ?? defaultBodyFont;
  }

  static String labelFontOf(BuildContext context) {
    return Theme.of(context).textTheme.labelMedium?.fontFamily ?? defaultLabelFont;
  }

  static ThemeData build(
    NexaryxSkin skin, {
    bool isAr = true,
    NexaryxFontStyle fontStyle = NexaryxFontStyle.editorial,
  }) {
    final p = NexaryxPalette.forSkin(skin);
    final isDark = p.brightness == Brightness.dark;
    final displayFont = isAr ? fontStyle.displayFamily : englishFont;
    final bodyFont = isAr ? fontStyle.bodyFamily : englishFont;
    final labelFont = isAr ? fontStyle.labelFamily : englishFont;

    final colorScheme = ColorScheme(
      brightness: p.brightness,
      primary: p.gold,
      onPrimary: p.onGold,
      secondary: p.accentSecondary,
      onSecondary: Colors.white,
      error: p.advanced,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.text,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.panel,
      surfaceContainer: p.panel,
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
          bodyColor: p.text,
          displayColor: p.text,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.surface,
      fontFamily: bodyFont,
      extensions: [p],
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
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        shape: Border(bottom: BorderSide(color: p.line.withValues(alpha: 0.75))),
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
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
        hintStyle: TextStyle(fontFamily: bodyFont, color: p.sub, fontSize: 14),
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
        labelStyle: TextStyle(fontFamily: labelFont, fontSize: 12.5, fontWeight: FontWeight.w700, color: p.text),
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
          return states.contains(WidgetState.selected) ? Colors.white : p.sub;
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
          foregroundColor: Colors.white,
          textStyle: TextStyle(fontFamily: labelFont, fontWeight: FontWeight.w700, fontSize: 13.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.stroke),
          backgroundColor: p.panel,
          textStyle: TextStyle(fontFamily: labelFont, fontWeight: FontWeight.w700, fontSize: 13.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? p.panel : const Color(0xFF241A2D),
        contentTextStyle: TextStyle(fontFamily: labelFont, color: Colors.white, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.stroke.withValues(alpha: 0.6)),
        ),
      ),
    );
  }
}
