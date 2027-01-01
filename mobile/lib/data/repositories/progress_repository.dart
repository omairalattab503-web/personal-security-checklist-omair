import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.completed,
    required this.ignored,
    required this.bookmarks,
    required this.viewedItems,
    required this.recentItemIds,
    this.readStories = const {},
    required this.language,
    required this.themeMode,
    this.skin,
    this.lastLightSkin,
    this.lastDarkSkin,
    this.fontStyle,
    this.displayName = '',
    this.avatarPresetId,
    this.onboardingCompleted = false,
    this.onboardingVersion = 0,
    this.onboardingResumeStep = 0,
    this.autoUpdateEnabled = true,
    this.biometricLockEnabled = false,
  });

  final Map<String, bool> completed;
  final Map<String, bool> ignored;
  final Set<String> bookmarks;
  final Set<String> viewedItems;
  final List<String> recentItemIds;
  final Set<String> readStories;
  final String language;
  final String themeMode;
  final String? skin;
  final String? lastLightSkin;
  final String? lastDarkSkin;
  final String? fontStyle;
  final String displayName;
  /// Optional bundled non-portrait avatar preset ID (`<= 40` chars).
  final String? avatarPresetId;
  final bool onboardingCompleted;
  final int onboardingVersion;
  final int onboardingResumeStep;
  final bool autoUpdateEnabled;
  final bool biometricLockEnabled;
}

/// Local-only persistence using SharedPreferences (no tracking or cloud sync).
///
/// Tier 2 keys respect [scopePrefix] (`''` for Guest legacy keys, or
/// `'acct_<sha256_12(uid)>_'` for signed-in accounts). Device-level flags
/// (`onboardingCompleted`, `autoUpdateEnabled`, `biometricLockEnabled`) remain
/// unprefixed device-scoped preferences.
class ProgressRepository {
  ProgressRepository({String scopePrefix = ''}) : _scopePrefix = scopePrefix;

  String _scopePrefix;
  String get scopePrefix => _scopePrefix;
  void setScopePrefix(String prefix) => _scopePrefix = prefix;
  String _k(String base) => _scopePrefix.isEmpty ? base : '$_scopePrefix$base';

  static const _kCompleted = 'nx_completed_v1';
  static const _kIgnored = 'nx_ignored_v1';
  static const _kBookmarks = 'nx_bookmarks_v1';
  static const _kViewed = 'nx_viewed_v1';
  static const _kRecent = 'nx_recent_v1';
  static const _kReadStories = 'nx_read_stories_v1';
  static const _kLanguage = 'nx_language_v1';
  static const _kTheme = 'nx_theme_v1';
  static const _kSkin = 'nx_skin_v2';
  static const _kLastLightSkin = 'nx_last_light_skin_v1';
  static const _kLastDarkSkin = 'nx_last_dark_skin_v1';
  static const _kFont = 'nx_font_v2';
  static const _kDisplayName = 'nx_display_name_v1';
  static const _kAvatarPreset = 'nx_avatar_preset_v1';
  // Device-scoped flags (never account-prefixed, never uploaded, ZERO gender keys):
  static const _kOnboarding = 'nx_onboarding_done_v1';
  static const _kOnboardingVersion = 'nx_onboarding_version_v2';
  static const _kOnboardingStep = 'nx_onboarding_step_v2';
  static const _kAutoUpdate = 'nx_auto_update_v1';
  static const _kBiometricLock = 'nx_biometric_lock_v1';

  static const int currentOnboardingVersion = 2;

  Future<ProgressSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeMode = prefs.getString(_k(_kTheme)) ?? 'light';
    final completed = _readBoolMap(prefs.getString(_k(_kCompleted)));
    final bookmarks = (prefs.getStringList(_k(_kBookmarks)) ?? const []).toSet();
    final viewedItems = (prefs.getStringList(_k(_kViewed)) ?? const []).toSet();
    final readStories = (prefs.getStringList(_k(_kReadStories)) ?? const []).toSet();
    final rawDone = prefs.getBool(_kOnboarding) ?? false;
    final rawVersion = prefs.getInt(_kOnboardingVersion);
    final hasLegacyProgress = completed.isNotEmpty ||
        bookmarks.isNotEmpty ||
        viewedItems.isNotEmpty ||
        readStories.isNotEmpty;
    // Upgrade protection: existing users from v1.0.53/Phase 01/02 are NEVER
    // forced through the new onboarding experience.
    final effectiveDone = rawDone || (rawVersion == null && hasLegacyProgress);
    final resumeStep = effectiveDone ? 0 : (prefs.getInt(_kOnboardingStep) ?? 0).clamp(0, 5);
    final rawAvatar = prefs.getString(_k(_kAvatarPreset));
    final safeAvatar = (rawAvatar != null && rawAvatar.isNotEmpty && rawAvatar.length <= 40)
        ? rawAvatar
        : null;
    return ProgressSnapshot(
      completed: completed,
      ignored: _readBoolMap(prefs.getString(_k(_kIgnored))),
      bookmarks: bookmarks,
      viewedItems: viewedItems,
      recentItemIds: prefs.getStringList(_k(_kRecent)) ?? const [],
      readStories: readStories,
      language: prefs.getString(_k(_kLanguage)) == 'en' ? 'en' : 'ar',
      themeMode: themeMode,
      skin: prefs.getString(_k(_kSkin)) ?? (themeMode == 'dark' ? 'instaDark' : 'instaLight'),
      lastLightSkin: prefs.getString(_k(_kLastLightSkin)),
      lastDarkSkin: prefs.getString(_k(_kLastDarkSkin)),
      fontStyle: prefs.getString(_k(_kFont)) ?? 'editorial',
      displayName: prefs.getString(_k(_kDisplayName)) ?? '',
      avatarPresetId: safeAvatar,
      onboardingCompleted: effectiveDone,
      onboardingVersion: rawVersion ?? (effectiveDone ? 1 : 0),
      onboardingResumeStep: resumeStep,
      autoUpdateEnabled: prefs.getBool(_kAutoUpdate) ?? true,
      biometricLockEnabled: prefs.getBool(_kBiometricLock) ?? false,
    );
  }

  Future<void> saveCompleted(Map<String, bool> completed) async {
    final prefs = await SharedPreferences.getInstance();
    final filtered = Map<String, bool>.fromEntries(
      completed.entries.where((e) => e.value),
    );
    await prefs.setString(_k(_kCompleted), jsonEncode(filtered));
  }

  Future<void> saveIgnored(Map<String, bool> ignored) async {
    final prefs = await SharedPreferences.getInstance();
    final filtered = Map<String, bool>.fromEntries(
      ignored.entries.where((e) => e.value),
    );
    await prefs.setString(_k(_kIgnored), jsonEncode(filtered));
  }

  Future<void> saveBookmarks(Set<String> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_k(_kBookmarks), bookmarks.toList()..sort());
  }

  Future<void> saveViewed(Set<String> viewed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_k(_kViewed), viewed.toList()..sort());
  }

  Future<void> saveRecent(List<String> recentIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_k(_kRecent), recentIds);
  }

  Future<void> saveReadStories(Set<String> readStories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_k(_kReadStories), readStories.toList()..sort());
  }

  Future<void> saveLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kLanguage), language);
  }

  Future<void> saveThemeMode(String themeMode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kTheme), themeMode);
  }

  Future<void> saveSkin(String skin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kSkin), skin);
  }

  Future<void> saveLastLightSkin(String skin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kLastLightSkin), skin);
  }

  Future<void> saveLastDarkSkin(String skin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kLastDarkSkin), skin);
  }

  Future<void> saveFontStyle(String fontStyle) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kFont), fontStyle);
  }

  Future<void> saveDisplayName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_kDisplayName), name.trim());
  }

  Future<void> saveAvatarPresetId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id.isEmpty || id.length > 40) {
      await prefs.remove(_k(_kAvatarPreset));
    } else {
      await prefs.setString(_k(_kAvatarPreset), id);
    }
  }

  Future<void> saveOnboardingCompleted(bool done, {int version = currentOnboardingVersion}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboarding, done);
    if (done) {
      await prefs.setInt(_kOnboardingVersion, version);
      await prefs.remove(_kOnboardingStep);
    } else {
      await prefs.remove(_kOnboardingStep);
    }
  }

  Future<void> saveOnboardingStep(int step) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kOnboardingStep, step.clamp(0, 5));
  }

  Future<void> saveAutoUpdateEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoUpdate, enabled);
  }

  Future<void> saveBiometricLockEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricLock, enabled);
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
