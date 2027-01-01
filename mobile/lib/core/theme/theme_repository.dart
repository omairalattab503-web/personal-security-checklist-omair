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
  ThemeRepository({String scopePrefix = ''}) : _scopePrefix = scopePrefix;

  String _scopePrefix;
  String get scopePrefix => _scopePrefix;
  void setScopePrefix(String prefix) => _scopePrefix = prefix;
  String _k(String base) => _scopePrefix.isEmpty ? base : '$_scopePrefix$base';

  static const keySkin = 'nx_skin_v2';
  static const keyThemeMode = 'nx_theme_v1';
  static const keyFont = 'nx_font_v2';
  static const keyLanguage = 'nx_language_v1';
  static const keyLastLightSkin = 'nx_last_light_skin_v1';
  static const keyLastDarkSkin = 'nx_last_dark_skin_v1';

  Future<ThemePreferencesSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString(_k(keyThemeMode)) ?? 'light';
    return ThemePreferencesSnapshot(
      themeIdRaw: prefs.getString(_k(keySkin)),
      themeModeRaw: mode,
      fontStyleRaw: prefs.getString(_k(keyFont)) ?? 'editorial',
      languageRaw: prefs.getString(_k(keyLanguage)) == 'en' ? 'en' : 'ar',
      lastLightThemeIdRaw: prefs.getString(_k(keyLastLightSkin)),
      lastDarkThemeIdRaw: prefs.getString(_k(keyLastDarkSkin)),
    );
  }

  Future<void> saveThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(keySkin), id);
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(keyThemeMode), mode);
  }

  Future<void> saveFontStyle(String fontStyle) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(keyFont), fontStyle);
  }

  Future<void> saveLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(keyLanguage), language);
  }

  Future<void> saveLastLightThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(keyLastLightSkin), id);
  }

  Future<void> saveLastDarkThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(keyLastDarkSkin), id);
  }
}
