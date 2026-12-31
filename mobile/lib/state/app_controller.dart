import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/nexaryx_colors.dart';
import '../data/models/bundle_models.dart';
import '../data/models/user_state.dart';
import '../data/repositories/progress_repository.dart';

class AppController extends ChangeNotifier {
  AppController({
    required NexaryxBundle bundle,
    required ProgressRepository repository,
    required ProgressSnapshot initialState,
  })  : _bundle = bundle,
        _repository = repository,
        _completed = Map<String, bool>.from(initialState.completed),
        _ignored = Map<String, bool>.from(initialState.ignored),
        _bookmarks = Set<String>.from(initialState.bookmarks),
        _isAr = initialState.language != 'en',
        _themeMode = _parseThemeMode(initialState.themeMode),
        _skin = NexaryxSkin.fromName(initialState.skin),
        _lastDarkSkin = NexaryxSkin.fromName(initialState.skin).isLight
            ? NexaryxSkin.obsidianGold
            : NexaryxSkin.fromName(initialState.skin),
        _fontStyle = NexaryxFontStyle.fromName(initialState.fontStyle),
        _autoUpdateEnabled = initialState.autoUpdateEnabled;

  NexaryxBundle _bundle;
  final ProgressRepository _repository;

  final Map<String, bool> _completed;
  final Map<String, bool> _ignored;
  final Set<String> _bookmarks;
  bool _isAr;
  ThemeMode _themeMode;
  NexaryxSkin _skin;
  NexaryxSkin _lastDarkSkin;
  NexaryxFontStyle _fontStyle;
  bool _autoUpdateEnabled;

  NexaryxBundle get bundle => _bundle;
  bool get isAr => _isAr;
  Locale get locale => Locale(_isAr ? 'ar' : 'en');
  ThemeMode get themeMode => _themeMode;
  NexaryxSkin get skin => _skin;
  NexaryxFontStyle get fontStyle => _fontStyle;
  bool get autoUpdateEnabled => _autoUpdateEnabled;
  AppStrings get strings => AppStrings(_isAr);

  /// Gamified security rank index (0..4) derived from overall completion percentage.
  int get securityRankIndex {
    final pct = overallStats.percent;
    if (pct >= 90) return 4;
    if (pct >= 65) return 3;
    if (pct >= 40) return 2;
    if (pct >= 15) return 1;
    return 0;
  }

  Set<String> get bookmarks => Set.unmodifiable(_bookmarks);

  static String itemBookmarkKey(String itemId) => 'item:$itemId';
  static String articleBookmarkKey(String slug) => 'article:$slug';

  /// Seamlessly hot-swaps updated checklist & article content while keeping
  /// all local progress, ignored flags, and bookmarks intact.
  void applyUpdatedBundle(NexaryxBundle next) {
    if (next.sections.isEmpty || next.totalItems == 0) return;
    _bundle = next;
    notifyListeners();
  }

  Future<void> setAutoUpdateEnabled(bool enabled) async {
    if (_autoUpdateEnabled == enabled) return;
    _autoUpdateEnabled = enabled;
    notifyListeners();
    await _repository.saveAutoUpdateEnabled(enabled);
  }

  bool isIgnored(String itemId) => _ignored[itemId] == true;
  bool isCompleted(String itemId) => !isIgnored(itemId) && _completed[itemId] == true;
  bool isItemBookmarked(String itemId) => _bookmarks.contains(itemBookmarkKey(itemId));
  bool isArticleBookmarked(String slug) => _bookmarks.contains(articleBookmarkKey(slug));

  ProgressStats computeStats(Iterable<ChecklistItem> items) {
    var done = 0;
    var total = 0;
    var ignored = 0;
    for (final item in items) {
      if (isIgnored(item.id)) {
        ignored++;
      } else {
        total++;
        if (isCompleted(item.id)) done++;
      }
    }
    return ProgressStats(done: done, total: total, ignored: ignored);
  }

  ProgressStats get overallStats =>
      computeStats(_bundle.sections.expand((s) => s.checklist));

  ProgressStats priorityStats(String priority) {
    final target = priority.toLowerCase();
    return computeStats(
      _bundle.sections
          .expand((s) => s.checklist)
          .where((i) => i.priority.toLowerCase() == target),
    );
  }

  ProgressStats sectionStats(SecuritySection section) => computeStats(section.checklist);

  RecommendedStep? get nextRecommendedStep {
    for (final rank in [0, 1, 2, 3]) {
      for (final section in _bundle.sections) {
        for (final item in section.checklist) {
          if (item.priorityRank == rank && !isIgnored(item.id) && !isCompleted(item.id)) {
            return RecommendedStep(section: section, item: item);
          }
        }
      }
    }
    return null;
  }

  List<SecuritySection> searchSections(String rawQuery) {
    final q = normalizeSearch(rawQuery);
    if (q.isEmpty) return _bundle.sections;
    return _bundle.sections.where((section) {
      final hay = normalizeSearch([
        section.ar.title,
        section.ar.description,
        section.en.title,
        section.en.description,
        section.slug.replaceAll('-', ' '),
      ].join(' '));
      return hay.contains(q);
    }).toList(growable: false);
  }

  List<SearchItemHit> searchItems(String rawQuery, {int limit = 40}) {
    final q = normalizeSearch(rawQuery);
    if (q.isEmpty) return const [];
    final hits = <SearchItemHit>[];
    for (final section in _bundle.sections) {
      for (final item in section.checklist) {
        final hay = normalizeSearch([
          item.ar.point,
          item.ar.details,
          item.en.point,
          item.en.details,
          section.ar.title,
          section.en.title,
        ].join(' '));
        if (hay.contains(q)) {
          hits.add(SearchItemHit(section: section, item: item));
          if (hits.length >= limit) return hits;
        }
      }
    }
    return hits;
  }

  List<SearchItemHit> get bookmarkedItems {
    final hits = <SearchItemHit>[];
    for (final section in _bundle.sections) {
      for (final item in section.checklist) {
        if (isItemBookmarked(item.id)) {
          hits.add(SearchItemHit(section: section, item: item));
        }
      }
    }
    return hits;
  }

  List<GuideArticle> get bookmarkedArticles => _bundle.articles
      .where((a) => isArticleBookmarked(a.slug))
      .toList(growable: false);

  Future<void> toggleLanguage() => setLanguage(!_isAr);

  Future<void> setLanguage(bool arabic) async {
    if (_isAr == arabic) return;
    _isAr = arabic;
    notifyListeners();
    await _repository.saveLanguage(arabic ? 'ar' : 'en');
  }

  Future<void> setSkin(NexaryxSkin next) async {
    if (_skin == next) return;
    _skin = next;
    if (!next.isLight) _lastDarkSkin = next;
    _themeMode = next.isLight ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    await Future.wait([
      _repository.saveSkin(next.name),
      _repository.saveThemeMode(_themeModeName(_themeMode)),
    ]);
  }

  Future<void> setFontStyle(NexaryxFontStyle next) async {
    if (_fontStyle == next) return;
    _fontStyle = next;
    notifyListeners();
    await _repository.saveFontStyle(next.name);
  }

  Future<void> toggleQuickTheme() {
    return setSkin(_skin.isLight ? _lastDarkSkin : NexaryxSkin.rosePearl);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    if (mode == ThemeMode.light) {
      _skin = NexaryxSkin.rosePearl;
    } else if (mode == ThemeMode.dark && _skin.isLight) {
      _skin = _lastDarkSkin;
    }
    notifyListeners();
    await Future.wait([
      _repository.saveThemeMode(_themeModeName(mode)),
      _repository.saveSkin(_skin.name),
    ]);
  }

  Future<void> toggleCompleted(String itemId) async {
    if (isIgnored(itemId)) return;
    if (_completed[itemId] == true) {
      _completed.remove(itemId);
    } else {
      _completed[itemId] = true;
    }
    notifyListeners();
    await _repository.saveCompleted(_completed);
  }

  Future<void> setCompleted(String itemId, bool value) async {
    if (isIgnored(itemId)) return;
    if (value) {
      _completed[itemId] = true;
    } else {
      _completed.remove(itemId);
    }
    notifyListeners();
    await _repository.saveCompleted(_completed);
  }

  Future<void> toggleIgnored(String itemId) async {
    if (_ignored[itemId] == true) {
      _ignored.remove(itemId);
    } else {
      _ignored[itemId] = true;
      _completed.remove(itemId);
    }
    notifyListeners();
    await Future.wait([
      _repository.saveIgnored(_ignored),
      _repository.saveCompleted(_completed),
    ]);
  }

  Future<void> toggleItemBookmark(String itemId) async {
    final key = itemBookmarkKey(itemId);
    if (!_bookmarks.add(key)) _bookmarks.remove(key);
    notifyListeners();
    await _repository.saveBookmarks(_bookmarks);
  }

  Future<void> toggleArticleBookmark(String slug) async {
    final key = articleBookmarkKey(slug);
    if (!_bookmarks.add(key)) _bookmarks.remove(key);
    notifyListeners();
    await _repository.saveBookmarks(_bookmarks);
  }

  String exportBackupJson() {
    return BackupCodec.encode(
      BackupPayload(
        completed: _completed,
        ignored: _ignored,
        bookmarks: _bookmarks,
        language: _isAr ? 'ar' : 'en',
        themeMode: _themeModeName(_themeMode),
        skin: _skin.name,
        fontStyle: _fontStyle.name,
      ),
    );
  }

  Future<bool> importBackupJson(String raw) async {
    final payload = BackupCodec.tryDecode(raw);
    if (payload == null) return false;
    _completed
      ..clear()
      ..addAll(payload.completed);
    _ignored
      ..clear()
      ..addAll(payload.ignored);
    _bookmarks
      ..clear()
      ..addAll(payload.bookmarks);
    _isAr = payload.language != 'en';
    _themeMode = _parseThemeMode(payload.themeMode);
    if (payload.skin != null) {
      _skin = NexaryxSkin.fromName(payload.skin);
      if (!_skin.isLight) _lastDarkSkin = _skin;
    }
    if (payload.fontStyle != null) {
      _fontStyle = NexaryxFontStyle.fromName(payload.fontStyle);
    }
    notifyListeners();
    await Future.wait([
      _repository.saveCompleted(_completed),
      _repository.saveIgnored(_ignored),
      _repository.saveBookmarks(_bookmarks),
      _repository.saveLanguage(payload.language),
      _repository.saveThemeMode(payload.themeMode),
      _repository.saveSkin(_skin.name),
      _repository.saveFontStyle(_fontStyle.name),
    ]);
    return true;
  }

  Future<void> resetProgress() async {
    _completed.clear();
    _ignored.clear();
    notifyListeners();
    await Future.wait([
      _repository.saveCompleted(_completed),
      _repository.saveIgnored(_ignored),
    ]);
  }

  static ThemeMode _parseThemeMode(String raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  static String _themeModeName(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
  }
}
