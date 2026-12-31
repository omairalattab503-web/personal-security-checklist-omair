import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nexaryx_colors.dart';

class NexaryxTheme {
  static const fontFamily = 'IBMPlexSansArabic';
  static const monoFamily = 'JetBrainsMono';

  static ThemeData build(NexaryxSkin skin) {
    final p = NexaryxPalette.forSkin(skin);
    final isDark = p.brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: p.brightness,
      primary: p.gold,
      onPrimary: p.onGold,
      secondary: p.accentSecondary,
      onSecondary: p.onGold,
      error: p.advanced,
      onError: isDark ? const Color(0xFF1A0505) : Colors.white,
      surface: p.surface,
      onSurface: p.text,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.panel,
      surfaceContainer: p.panel,
      surfaceContainerHigh: Color.alphaBlend(p.gold.withValues(alpha: 0.06), p.panel),
      surfaceContainerHighest: p.track,
      onSurfaceVariant: p.sub,
      outline: p.line,
      outlineVariant: p.line,
    );

    final baseText = Typography.material2021(platform: TargetPlatform.android)
        .englishLike
        .apply(
          fontFamily: fontFamily,
          bodyColor: p.text,
          displayColor: p.text,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.surface,
      fontFamily: fontFamily,
      extensions: [p],
      textTheme: baseText.copyWith(
        headlineLarge: baseText.headlineLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.28),
        headlineMedium: baseText.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.32),
        headlineSmall: baseText.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.35),
        titleLarge: baseText.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.38),
        titleMedium: baseText.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.4),
        titleSmall: baseText.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.4),
        bodyLarge: baseText.bodyLarge?.copyWith(height: 1.65),
        bodyMedium: baseText.bodyMedium?.copyWith(height: 1.6),
        bodySmall: baseText.bodySmall?.copyWith(color: p.sub, height: 1.5),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        shape: Border(bottom: BorderSide(color: p.line.withValues(alpha: 0.7))),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: p.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.panel,
        hintStyle: TextStyle(color: p.sub, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.gold, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.panel,
        selectedColor: p.tint,
        side: BorderSide(color: p.line),
        checkmarkColor: p.gold,
        labelStyle: TextStyle(fontFamily: fontFamily, fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.line),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(color: p.sub, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? p.onGold : p.sub;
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
          foregroundColor: p.onGold,
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.stroke),
          backgroundColor: p.panel.withValues(alpha: 0.65),
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? p.panel : p.text,
        contentTextStyle: const TextStyle(fontFamily: fontFamily, color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.stroke),
        ),
      ),
    );
  }
}
