import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence for theme, typography, language, and quick-toggle memory.
///
/// Reuses existing SharedPreferences keys (`nx_skin_v2`, `nx_font_v2`,
/// `nx_theme_v1`, `nx_language_v1`) so existing users keep their exact saved
/// appearance across upgrades without any migration prompt or cloud sync.
class ThemePreferencesSnapshot {
  const ThemePreferencesSnapshot({
    required this.themeIdRaw,
    required this.themeModeRaw,
    required this.fontStyleRaw,
    required this.languageRaw,
    this.lastLightThemeIdRaw,
    this.lastDarkThemeIdRaw,
  });

  final String? themeIdRaw;
  final String themeModeRaw;
  final String fontStyleRaw;
  final String languageRaw;
  final String? lastLightThemeIdRaw;
  final String? lastDarkThemeIdRaw;
}

class ThemeRepository {
  static const keySkin = 'nx_skin_v2';
  static const keyThemeMode = 'nx_theme_v1';
  static const keyFont = 'nx_font_v2';
  static const keyLanguage = 'nx_language_v1';
  static const keyLastLightSkin = 'nx_last_light_skin_v1';
  static const keyLastDarkSkin = 'nx_last_dark_skin_v1';

  Future<ThemePreferencesSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString(keyThemeMode) ?? 'light';
    return ThemePreferencesSnapshot(
      themeIdRaw: prefs.getString(keySkin),
      themeModeRaw: mode,
      fontStyleRaw: prefs.getString(keyFont) ?? 'editorial',
      languageRaw: prefs.getString(keyLanguage) == 'en' ? 'en' : 'ar',
      lastLightThemeIdRaw: prefs.getString(keyLastLightSkin),
      lastDarkThemeIdRaw: prefs.getString(keyLastDarkSkin),
    );
  }

  Future<void> saveThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keySkin, id);
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyThemeMode, mode);
  }

  Future<void> saveFontStyle(String fontStyle) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFont, fontStyle);
  }

  Future<void> saveLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLanguage, language);
  }

  Future<void> saveLastLightThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLastLightSkin, id);
  }

  Future<void> saveLastDarkThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLastDarkSkin, id);
  }
}
