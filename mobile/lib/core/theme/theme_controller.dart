import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cyberelle_theme_models.dart';
import 'cyberelle_theme_registry.dart';
import 'nexaryx_colors.dart';
import 'nexaryx_theme.dart';
import 'theme_repository.dart';

/// Dedicated appearance controller completely decoupled from app business logic.
///
/// Only changes to active [themeId], [fontStyle], or [isAr]/[locale] notify
/// listeners, preventing unnecessary `MaterialApp` rebuilds during checklist,
/// bookmark, XP, BASIRAH, or profile-name updates.
class ThemeController extends ChangeNotifier {
  ThemeController({
    ThemeRepository? repository,
    CyberelleThemeId initialThemeId = CyberelleThemeId.instaLight,
    NexaryxFontStyle initialFontStyle = NexaryxFontStyle.editorial,
    bool initialIsAr = true,
    CyberelleThemeId? initialLastLightThemeId,
    CyberelleThemeId? initialLastDarkThemeId,
  })  : _repository = repository ?? ThemeRepository(),
        _themeId = initialThemeId,
        _fontStyle = initialFontStyle,
        _isAr = initialIsAr,
        _lastLightThemeId = initialLastLightThemeId != null &&
                CyberelleThemeRegistry.byId(initialLastLightThemeId).isLight
            ? initialLastLightThemeId
            : (CyberelleThemeRegistry.byId(initialThemeId).isLight
                ? initialThemeId
                : CyberelleThemeId.instaLight),
        _lastDarkThemeId = initialLastDarkThemeId != null &&
                CyberelleThemeRegistry.byId(initialLastDarkThemeId).isDark
            ? initialLastDarkThemeId
            : (CyberelleThemeRegistry.byId(initialThemeId).isDark
                ? initialThemeId
                : CyberelleThemeId.instaDark);

  final ThemeRepository _repository;
  final Map<String, ThemeData> _themeCache = {};
  VoidCallback? onPreferencesChanged;

  void setScopePrefix(String prefix) => _repository.setScopePrefix(prefix);

  /// Reloads appearance preferences from the active account scope.
  Future<void> reloadFromScope(String scopePrefix) async {
    _repository.setScopePrefix(scopePrefix);
    final snap = await _repository.load();
    final nextId = CyberelleThemeRegistry.resolveId(
      snap.themeIdRaw,
      fallbackThemeMode: snap.themeModeRaw,
    );
    final nextLight = CyberelleThemeRegistry.tryParseId(snap.lastLightThemeIdRaw);
    final nextDark = CyberelleThemeRegistry.tryParseId(snap.lastDarkThemeIdRaw);
    final nextFont = NexaryxFontStyle.fromName(snap.fontStyleRaw);
    final nextIsAr = snap.languageRaw != 'en';

    final changed = _themeId != nextId ||
        _fontStyle != nextFont ||
        _isAr != nextIsAr;
    _themeId = nextId;
    _fontStyle = nextFont;
    _isAr = nextIsAr;
    _lastLightThemeId = (nextLight != null &&
            CyberelleThemeRegistry.byId(nextLight).isLight)
        ? nextLight
        : (CyberelleThemeRegistry.byId(nextId).isLight
            ? nextId
            : CyberelleThemeId.instaLight);
    _lastDarkThemeId = (nextDark != null &&
            CyberelleThemeRegistry.byId(nextDark).isDark)
        ? nextDark
        : (CyberelleThemeRegistry.byId(nextId).isDark
            ? nextId
            : CyberelleThemeId.instaDark);
    if (changed) notifyListeners();
  }

  CyberelleThemeId _themeId;
  CyberelleThemeId _lastLightThemeId;
  CyberelleThemeId _lastDarkThemeId;
  NexaryxFontStyle _fontStyle;
  bool _isAr;

  CyberelleThemeId get themeId => _themeId;
  CyberelleThemeDefinition get definition =>
      CyberelleThemeRegistry.byId(_themeId);
  NexaryxPalette get palette => definition.palette;
  CyberelleSurfaceTokens get surfaceTokens => definition.surfaceTokens;
  SystemUiOverlayStyle get systemOverlayStyle =>
      surfaceTokens.systemOverlayStyle;
  NexaryxSkin get skin => CyberelleThemeRegistry.legacySkinFallback(_themeId);
  CyberelleThemeId get lastLightThemeId => _lastLightThemeId;
  CyberelleThemeId get lastDarkThemeId => _lastDarkThemeId;
  NexaryxFontStyle get fontStyle => _fontStyle;
  bool get isAr => _isAr;
  Locale get locale => Locale(_isAr ? 'ar' : 'en');
  ThemeMode get themeMode =>
      definition.isLight ? ThemeMode.light : ThemeMode.dark;

  /// Active cached [ThemeData] for `MaterialApp`.
  ThemeData get activeThemeData => themeDataFor(_themeId);

  /// Memoized [ThemeData] builder for both active app rendering and strictly
  /// isolated Theme Studio previews (zero state or storage side effects).
  ThemeData themeDataFor(
    CyberelleThemeId id, {
    NexaryxFontStyle? fontStyle,
    bool? isAr,
  }) {
    final effFont = fontStyle ?? _fontStyle;
    final effAr = isAr ?? _isAr;
    final key = '${id.name}:${effFont.name}:${effAr ? 'ar' : 'en'}';
    return _themeCache.putIfAbsent(
      key,
      () => NexaryxTheme.buildForId(id, isAr: effAr, fontStyle: effFont),
    );
  }

  /// Commits and persists a new theme selection (all 20 themes supported).
  Future<void> setThemeId(CyberelleThemeId next) async {
    if (_themeId == next) return;
    _themeId = next;
    final def = CyberelleThemeRegistry.byId(next);
    if (def.isLight) {
      _lastLightThemeId = next;
    } else {
      _lastDarkThemeId = next;
    }
    notifyListeners();
    await Future.wait([
      _repository.saveThemeId(next.name),
      _repository.saveThemeMode(def.isLight ? 'light' : 'dark'),
      if (def.isLight)
        _repository.saveLastLightThemeId(next.name)
      else
        _repository.saveLastDarkThemeId(next.name),
    ]);
    onPreferencesChanged?.call();
  }

  Future<void> setSkin(NexaryxSkin next) =>
      setThemeId(CyberelleThemeRegistry.fromSkin(next));

  Future<void> setFontStyle(NexaryxFontStyle next) async {
    if (_fontStyle == next) return;
    _fontStyle = next;
    notifyListeners();
    await _repository.saveFontStyle(next.name);
    onPreferencesChanged?.call();
  }

  Future<void> setLanguage(bool arabic) async {
    if (_isAr == arabic) return;
    _isAr = arabic;
    notifyListeners();
    await _repository.saveLanguage(arabic ? 'ar' : 'en');
    onPreferencesChanged?.call();
  }

  Future<void> toggleQuickTheme() {
    return setThemeId(
      definition.isLight ? _lastDarkThemeId : _lastLightThemeId,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == ThemeMode.light) {
      await setThemeId(_lastLightThemeId);
    } else if (mode == ThemeMode.dark && definition.isLight) {
      await setThemeId(_lastDarkThemeId);
    }
  }

  /// Applies validated appearance values imported from `BackupCodec` safely.
  Future<void> applyImportedAppearance({
    required bool isAr,
    required CyberelleThemeId themeId,
    NexaryxFontStyle? fontStyle,
  }) async {
    final def = CyberelleThemeRegistry.byId(themeId);
    final changed = _isAr != isAr ||
        _themeId != themeId ||
        (fontStyle != null && _fontStyle != fontStyle);
    _isAr = isAr;
    _themeId = themeId;
    if (def.isLight) {
      _lastLightThemeId = themeId;
    } else {
      _lastDarkThemeId = themeId;
    }
    if (fontStyle != null) _fontStyle = fontStyle;
    if (changed) notifyListeners();
    await Future.wait([
      _repository.saveLanguage(isAr ? 'ar' : 'en'),
      _repository.saveThemeId(themeId.name),
      _repository.saveThemeMode(def.isLight ? 'light' : 'dark'),
      if (def.isLight)
        _repository.saveLastLightThemeId(themeId.name)
      else
        _repository.saveLastDarkThemeId(themeId.name),
      if (fontStyle != null) _repository.saveFontStyle(fontStyle.name),
    ]);
  }
}
