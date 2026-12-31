import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.completed,
    required this.ignored,
    required this.bookmarks,
    required this.language,
    required this.themeMode,
    this.skin,
    this.fontStyle,
    this.autoUpdateEnabled = true,
  });

  final Map<String, bool> completed;
  final Map<String, bool> ignored;
  final Set<String> bookmarks;
  final String language;
  final String themeMode;
  final String? skin;
  final String? fontStyle;
  final bool autoUpdateEnabled;
}

/// Local-only persistence using SharedPreferences (no tracking or cloud sync).
class ProgressRepository {
  static const _kCompleted = 'nx_completed_v1';
  static const _kIgnored = 'nx_ignored_v1';
  static const _kBookmarks = 'nx_bookmarks_v1';
  static const _kLanguage = 'nx_language_v1';
  static const _kTheme = 'nx_theme_v1';
  static const _kSkin = 'nx_skin_v1';
  static const _kFont = 'nx_font_v1';
  static const _kAutoUpdate = 'nx_auto_update_v1';

  Future<ProgressSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeMode = switch (prefs.getString(_kTheme)) {
      'light' => 'light',
      'system' => 'system',
      _ => 'dark',
    };
    return ProgressSnapshot(
      completed: _readBoolMap(prefs.getString(_kCompleted)),
      ignored: _readBoolMap(prefs.getString(_kIgnored)),
      bookmarks: (prefs.getStringList(_kBookmarks) ?? const []).toSet(),
      language: prefs.getString(_kLanguage) == 'en' ? 'en' : 'ar',
      themeMode: themeMode,
      skin: prefs.getString(_kSkin) ?? (themeMode == 'light' ? 'rosePearl' : 'obsidianGold'),
      fontStyle: prefs.getString(_kFont) ?? 'alexandria',
      autoUpdateEnabled: prefs.getBool(_kAutoUpdate) ?? true,
    );
  }

  Future<void> saveCompleted(Map<String, bool> completed) async {
    final prefs = await SharedPreferences.getInstance();
    final filtered = Map<String, bool>.fromEntries(
      completed.entries.where((e) => e.value),
    );
    await prefs.setString(_kCompleted, jsonEncode(filtered));
  }

  Future<void> saveIgnored(Map<String, bool> ignored) async {
    final prefs = await SharedPreferences.getInstance();
    final filtered = Map<String, bool>.fromEntries(
      ignored.entries.where((e) => e.value),
    );
    await prefs.setString(_kIgnored, jsonEncode(filtered));
  }

  Future<void> saveBookmarks(Set<String> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kBookmarks, bookmarks.toList()..sort());
  }

  Future<void> saveLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguage, language);
  }

  Future<void> saveThemeMode(String themeMode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, themeMode);
  }

  Future<void> saveSkin(String skin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSkin, skin);
  }

  Future<void> saveFontStyle(String fontStyle) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kFont, fontStyle);
  }

  Future<void> saveAutoUpdateEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoUpdate, enabled);
  }

  Map<String, bool> _readBoolMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final map = <String, bool>{};
      for (final entry in decoded.entries) {
        if (entry.key is String && entry.value == true) {
          map[entry.key as String] = true;
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }
}
