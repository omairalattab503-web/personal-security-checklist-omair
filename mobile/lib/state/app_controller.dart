import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/cyberelle_theme_models.dart';
import '../core/theme/cyberelle_theme_registry.dart';
import '../core/theme/nexaryx_colors.dart';
import '../core/theme/theme_controller.dart';
import '../data/models/bundle_models.dart';
import '../data/models/story_models.dart';
import '../data/models/user_state.dart';
import '../data/repositories/progress_repository.dart';

class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.unlocked,
    required this.icon,
    required this.colors,
  });

  final String id;
  final bool unlocked;
  final IconData icon;
  final List<Color> colors;
}

class AppController extends ChangeNotifier {
  AppController({
    required NexaryxBundle bundle,
    required ProgressRepository repository,
    required ProgressSnapshot initialState,
    List<CyberStory> stories = const [],
    ThemeController? themeController,
  })  : _bundle = bundle,
        _stories = List.unmodifiable(stories),
        _repository = repository,
        _completed = Map<String, bool>.from(initialState.completed),
        _ignored = Map<String, bool>.from(initialState.ignored),
        _bookmarks = Set<String>.from(initialState.bookmarks),
        _viewedItems = Set<String>.from(initialState.viewedItems),
        _readStories = Set<String>.from(initialState.readStories),
        _recentItemIds = List<String>.from(initialState.recentItemIds),
        _themeController = themeController ??
            ThemeController(
              initialThemeId: CyberelleThemeRegistry.resolveId(
                initialState.skin,
                fallbackThemeMode: initialState.themeMode,
              ),
              initialFontStyle: NexaryxFontStyle.fromName(initialState.fontStyle),
              initialIsAr: initialState.language != 'en',
              initialLastLightThemeId:
                  CyberelleThemeRegistry.tryParseId(initialState.lastLightSkin),
              initialLastDarkThemeId:
                  CyberelleThemeRegistry.tryParseId(initialState.lastDarkSkin),
            ),
        _ownsThemeController = themeController == null,
        _displayName = initialState.displayName,
        _avatarPresetId = initialState.avatarPresetId,
        _onboardingCompleted = initialState.onboardingCompleted,
        _onboardingVersion = initialState.onboardingVersion,
        _onboardingResumeStep = initialState.onboardingResumeStep,
        _autoUpdateEnabled = initialState.autoUpdateEnabled,
        _biometricLockEnabled = initialState.biometricLockEnabled {
    _themeController.addListener(_onThemeChanged);
    _rebuildLibraryIndexes();
  }

  final ThemeController _themeController;
  final bool _ownsThemeController;

  void _onThemeChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    if (_ownsThemeController) _themeController.dispose();
    super.dispose();
  }

  NexaryxBundle _bundle;
  final List<CyberStory> _stories;
  final ProgressRepository _repository;
  late List<SearchItemHit> _allLessonHits;
  late Map<String, SearchItemHit> _lessonById;
  late Map<String, String> _itemSearchIndex;
  late Map<String, String> _sectionSearchIndex;

  static final _wsRegex = RegExp(r'\s+');

  void _rebuildLibraryIndexes() {
    final hits = <SearchItemHit>[];
    final byId = <String, SearchItemHit>{};
    final itemIdx = <String, String>{};
    final secIdx = <String, String>{};

    for (final section in _bundle.sections) {
      secIdx[section.slug] = normalizeSearch([
        section.ar.title,
        section.ar.description,
        section.en.title,
        section.en.description,
        section.slug.replaceAll('-', ' '),
      ].join(' '));
      for (final item in section.checklist) {
        final hit = SearchItemHit(section: section, item: item);
        hits.add(hit);
        byId[item.id] = hit;
        itemIdx[item.id] = normalizeSearch([
          item.ar.point,
          item.ar.details,
          item.en.point,
          item.en.details,
          section.ar.title,
          section.en.title,
        ].join(' '));
      }
    }

    _allLessonHits = List.unmodifiable(hits);
    _lessonById = byId;
    _itemSearchIndex = itemIdx;
    _sectionSearchIndex = secIdx;
  }

  final Map<String, bool> _completed;
  final Map<String, bool> _ignored;
  final Set<String> _bookmarks;
  final Set<String> _viewedItems;
  final Set<String> _readStories;
  final List<String> _recentItemIds;
  String _displayName;
  String? _avatarPresetId;
  bool _onboardingCompleted;
  int _onboardingVersion;
  int _onboardingResumeStep;
  bool _autoUpdateEnabled;
  bool _biometricLockEnabled;

  /// Optional callback invoked after Tier 2 learning/bookmark/story mutations.
  VoidCallback? onLearningChanged;

  Set<String> get readStories => Set.unmodifiable(_readStories);
  Map<String, bool> get completedMap => Map.unmodifiable(_completed);
  Map<String, bool> get ignoredMap => Map.unmodifiable(_ignored);

  Future<void> reloadFromScope(String scopePrefix) async {
    _repository.setScopePrefix(scopePrefix);
    final snap = await _repository.load();
    _completed
      ..clear()
      ..addAll(snap.completed);
    _ignored
      ..clear()
      ..addAll(snap.ignored);
    _bookmarks
      ..clear()
      ..addAll(snap.bookmarks);
    _viewedItems
      ..clear()
      ..addAll(snap.viewedItems);
    _readStories
      ..clear()
      ..addAll(snap.readStories);
    _recentItemIds
      ..clear()
      ..addAll(snap.recentItemIds);
    _displayName = snap.displayName;
    _avatarPresetId = snap.avatarPresetId;
    await _themeController.reloadFromScope(scopePrefix);
    notifyListeners();
  }

  Future<void> applySyncedLearning({
    required Iterable<String> completedLessonIds,
    required Iterable<String> ignoredLessonIds,
    required Iterable<String> viewedLessonIds,
    required Iterable<String> bookmarkedIds,
    required Iterable<String> readStoryIds,
    String? displayName,
    String? avatarPresetId,
    String? scopePrefix,
  }) async {
    if (scopePrefix != null) _repository.setScopePrefix(scopePrefix);
    _ignored
      ..clear()
      ..addEntries(ignoredLessonIds.map((id) => MapEntry(id, true)));
    _completed
      ..clear()
      ..addEntries(
        completedLessonIds
            .where((id) => _ignored[id] != true)
            .map((id) => MapEntry(id, true)),
      );
    _viewedItems
      ..clear()
      ..addAll(viewedLessonIds);
    _bookmarks
      ..clear()
      ..addAll(bookmarkedIds);
    _readStories
      ..clear()
      ..addAll(readStoryIds);
    if (displayName != null) _displayName = displayName;
    if (avatarPresetId != null) _avatarPresetId = avatarPresetId;
    notifyListeners();
    await Future.wait([
      _repository.saveCompleted(_completed),
      _repository.saveIgnored(_ignored),
      _repository.saveViewed(_viewedItems),
      _repository.saveBookmarks(_bookmarks),
      _repository.saveReadStories(_readStories),
      if (displayName != null) _repository.saveDisplayName(displayName),
      if (avatarPresetId != null) _repository.saveAvatarPresetId(avatarPresetId),
    ]);
  }

  NexaryxBundle get bundle => _bundle;
  List<CyberStory> get stories => _stories;
  ThemeController get themeController => _themeController;
  CyberelleThemeId get themeId => _themeController.themeId;
  bool get isAr => _themeController.isAr;
  Locale get locale => _themeController.locale;
  ThemeMode get themeMode => _themeController.themeMode;
  NexaryxSkin get skin => _themeController.skin;
  NexaryxFontStyle get fontStyle => _themeController.fontStyle;
  String get displayName => _displayName;
  String? get avatarPresetId => _avatarPresetId;
  bool get onboardingCompleted => _onboardingCompleted;
  int get onboardingVersion => _onboardingVersion;
  int get onboardingResumeStep => _onboardingResumeStep;
  bool get autoUpdateEnabled => _autoUpdateEnabled;
  bool get biometricLockEnabled => _biometricLockEnabled;
  AppStrings get strings => AppStrings(_themeController.isAr);

  Set<String> get bookmarks => Set.unmodifiable(_bookmarks);
  Set<String> get viewedItems => Set.unmodifiable(_viewedItems);
  int get viewedCount => _viewedItems.length;
  int get readStoriesCount => _stories.where((s) => _readStories.contains(s.id)).length;

  static String itemBookmarkKey(String itemId) => 'item:$itemId';
  static String articleBookmarkKey(String slug) => 'article:$slug';
  static String storyBookmarkKey(String storyId) => 'story:$storyId';

  bool isStoryRead(String storyId) => _readStories.contains(storyId);
  bool isStoryBookmarked(String storyId) => _bookmarks.contains(storyBookmarkKey(storyId));

  List<CyberStory> get bookmarkedStories =>
      _stories.where((s) => isStoryBookmarked(s.id)).toList(growable: false);

  Future<void> markStoryRead(String storyId) async {
    if (!_readStories.add(storyId)) return;
    notifyListeners();
    await _repository.saveReadStories(_readStories);
  }

  Future<void> toggleStoryBookmark(String storyId) async {
    final key = storyBookmarkKey(storyId);
    if (!_bookmarks.add(key)) _bookmarks.remove(key);
    notifyListeners();
    await _repository.saveBookmarks(_bookmarks);
  }

  List<CyberStory> searchStories(
    String rawQuery, {
    StoryCategory? category,
    bool savedOnly = false,
  }) {
    final q = normalizeSearch(rawQuery);
    return _stories.where((story) {
      if (category != null && story.category != category) return false;
      if (savedOnly && !isStoryBookmarked(story.id)) return false;
      if (q.isEmpty) return true;
      final hay = normalizeSearch([
        story.titleAr,
        story.titleEn,
        story.summaryAr,
        story.summaryEn,
        story.organizationAr,
        story.organizationEn,
        story.categoryLabelAr,
        story.categoryLabelEn,
        story.incidentDate,
      ].join(' '));
      return hay.contains(q);
    }).toList(growable: false);
  }

  List<CyberStory> relatedStories(CyberStory current, {int limit = 3}) {
    final sameCat = _stories.where((s) => s.id != current.id && s.category == current.category);
    final others = _stories.where((s) => s.id != current.id && s.category != current.category);
    return [...sameCat, ...others].take(limit).toList(growable: false);
  }

  /// Estimates calm reading time in minutes (1..10 min).
  static int estimateReadingMinutes(String text) {
    final words = text.trim().split(_wsRegex).where((w) => w.isNotEmpty).length;
    return (words / 140).ceil().clamp(1, 10);
  }

  /// Gamified security rank index (0..4) derived from overall completion percentage.
  int get securityRankIndex {
    final pct = overallStats.percent;
    if (pct >= 90) return 4;
    if (pct >= 65) return 3;
    if (pct >= 40) return 2;
    if (pct >= 15) return 1;
    return 0;
  }

  /// Real progress-driven achievements for the Profile screen.
  List<AchievementBadge> get achievements {
    final authSection = _bundle.sectionBySlug('authentication');
    final authDone = authSection == null
        ? 0
        : authSection.checklist.where((i) => isCompleted(i.id)).length;
    final totalDone = overallStats.done;
    final pct = overallStats.percent;
    return [
      AchievementBadge(
        id: 'first_step',
        unlocked: totalDone >= 1,
        icon: Icons.auto_awesome_rounded,
        colors: const [Color(0xFFFEDA75), Color(0xFFFA7E1E)],
      ),
      AchievementBadge(
        id: 'mindful_reader',
        unlocked: _viewedItems.length >= 5,
        icon: Icons.menu_book_rounded,
        colors: const [Color(0xFFD62976), Color(0xFFF472B6)],
      ),
      AchievementBadge(
        id: 'password_guardian',
        unlocked: authDone >= 3,
        icon: Icons.key_rounded,
        colors: const [Color(0xFF962FBF), Color(0xFF4F5BD5)],
      ),
      AchievementBadge(
        id: 'rising_star',
        unlocked: pct >= 25,
        icon: Icons.verified_user_rounded,
        colors: const [Color(0xFF10B981), Color(0xFF34D399)],
      ),
      AchievementBadge(
        id: 'cyber_elite',
        unlocked: pct >= 75,
        icon: Icons.workspace_premium_rounded,
        colors: const [Color(0xFFFA7E1E), Color(0xFFD62976)],
      ),
    ];
  }

  /// Deterministic daily cybersecurity tip picked from the real 258-item library.
  SearchItemHit get dailyTip {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return _allLessonHits[dayOfYear % _allLessonHits.length];
  }

  List<SearchItemHit> get allLessonHits => _allLessonHits;

  List<SearchItemHit> get recentLessons {
    return [
      for (final id in _recentItemIds)
        if (_lessonById.containsKey(id)) _lessonById[id]!,
    ];
  }

  List<SearchItemHit> relatedLessons(SecuritySection section, String excludeItemId, {int limit = 4}) {
    return section.checklist
        .where((i) => i.id != excludeItemId)
        .take(limit)
        .map((i) => SearchItemHit(section: section, item: i))
        .toList(growable: false);
  }

  void applyUpdatedBundle(NexaryxBundle next) {
    if (next.sections.isEmpty || next.totalItems == 0) return;
    _bundle = next;
    _rebuildLibraryIndexes();
    notifyListeners();
  }

  bool isIgnored(String itemId) => _ignored[itemId] == true;
  bool isCompleted(String itemId) => !isIgnored(itemId) && _completed[itemId] == true;
  bool isItemViewed(String itemId) => _viewedItems.contains(itemId);
  bool isItemBookmarked(String itemId) => _bookmarks.contains(itemBookmarkKey(itemId));
  bool isArticleBookmarked(String slug) => _bookmarks.contains(articleBookmarkKey(slug));

  Future<void> markItemViewed(String itemId) async {
    final addedViewed = _viewedItems.add(itemId);
    _recentItemIds.remove(itemId);
    _recentItemIds.insert(0, itemId);
    if (_recentItemIds.length > 10) {
      _recentItemIds.removeRange(10, _recentItemIds.length);
    }
    notifyListeners();
    await Future.wait([
      if (addedViewed) _repository.saveViewed(_viewedItems),
      _repository.saveRecent(_recentItemIds),
    ]);
  }

  Future<void> setDisplayName(String name) async {
    _displayName = name.trim();
    notifyListeners();
    await _repository.saveDisplayName(_displayName);
  }

  Future<void> setAvatarPresetId(String? presetId) async {
    final normalized = (presetId == null || presetId.trim().isEmpty)
        ? null
        : presetId.trim();
    if (normalized != null && normalized.length > 40) return;
    _avatarPresetId = normalized;
    notifyListeners();
    await _repository.saveAvatarPresetId(normalized);
    onLearningChanged?.call();
  }

  Future<void> saveOnboardingStep(int step) async {
    _onboardingResumeStep = step.clamp(0, 5);
    await _repository.saveOnboardingStep(_onboardingResumeStep);
  }

  Future<void> completeOnboarding() async {
    if (_onboardingCompleted && _onboardingVersion >= ProgressRepository.currentOnboardingVersion) {
      return;
    }
    _onboardingCompleted = true;
    _onboardingVersion = ProgressRepository.currentOnboardingVersion;
    _onboardingResumeStep = 0;
    notifyListeners();
    await _repository.saveOnboardingCompleted(true);
  }

  Future<void> replayOnboarding() async {
    _onboardingCompleted = false;
    _onboardingResumeStep = 0;
    notifyListeners();
    await _repository.saveOnboardingCompleted(false);
  }

  Future<void> setAutoUpdateEnabled(bool enabled) async {
    if (_autoUpdateEnabled == enabled) return;
    _autoUpdateEnabled = enabled;
    notifyListeners();
    await _repository.saveAutoUpdateEnabled(enabled);
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    if (_biometricLockEnabled == enabled) return;
    _biometricLockEnabled = enabled;
    notifyListeners();
    await _repository.saveBiometricLockEnabled(enabled);
  }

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
      final hay = _sectionSearchIndex[section.slug] ?? '';
      return hay.contains(q);
    }).toList(growable: false);
  }

  List<SearchItemHit> searchItems(String rawQuery, {int limit = 60, String? categorySlug}) {
    final q = normalizeSearch(rawQuery);
    final hits = <SearchItemHit>[];
    for (final hit in _allLessonHits) {
      if (categorySlug != null && hit.section.slug != categorySlug) continue;
      if (q.isEmpty) {
        hits.add(hit);
        continue;
      }
      final hay = _itemSearchIndex[hit.item.id] ?? '';
      if (hay.contains(q)) {
        hits.add(hit);
        if (hits.length >= limit) return hits;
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

  Future<void> toggleLanguage() => setLanguage(!isAr);

  Future<void> setLanguage(bool arabic) => _themeController.setLanguage(arabic);

  Future<void> setThemeId(CyberelleThemeId next) =>
      _themeController.setThemeId(next);

  Future<void> setSkin(NexaryxSkin next) => _themeController.setSkin(next);

  Future<void> setFontStyle(NexaryxFontStyle next) =>
      _themeController.setFontStyle(next);

  Future<void> toggleQuickTheme() => _themeController.toggleQuickTheme();

  Future<void> setThemeMode(ThemeMode mode) =>
      _themeController.setThemeMode(mode);

  Future<void> toggleCompleted(String itemId) async {
    if (isIgnored(itemId)) return;
    if (_completed[itemId] == true) {
      _completed.remove(itemId);
    } else {
      _completed[itemId] = true;
    }
    notifyListeners();
    await _repository.saveCompleted(_completed);
    onLearningChanged?.call();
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
    onLearningChanged?.call();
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
    onLearningChanged?.call();
  }

  Future<void> toggleItemBookmark(String itemId) async {
    final key = itemBookmarkKey(itemId);
    if (!_bookmarks.add(key)) _bookmarks.remove(key);
    notifyListeners();
    await _repository.saveBookmarks(_bookmarks);
    onLearningChanged?.call();
  }

  Future<void> toggleArticleBookmark(String slug) async {
    final key = articleBookmarkKey(slug);
    if (!_bookmarks.add(key)) _bookmarks.remove(key);
    notifyListeners();
    await _repository.saveBookmarks(_bookmarks);
    onLearningChanged?.call();
  }

  String exportBackupJson({
    Map<String, dynamic>? gamification,
    Set<String>? threatBookmarks,
    Set<String>? threatReadIds,
  }) {
    return BackupCodec.encode(
      BackupPayload(
        completed: _completed,
        ignored: _ignored,
        bookmarks: _bookmarks,
        language: isAr ? 'ar' : 'en',
        themeMode: _themeModeName(themeMode),
        // Always emit a legacy-safe 4-theme `skin` for older app versions.
        skin: skin.name,
        // Emit exact 20-theme ID as an optional additive field.
        themeId: themeId.name,
        fontStyle: fontStyle.name,
        displayName: _displayName.isNotEmpty ? _displayName : null,
        avatarPresetId: _avatarPresetId,
        readStories: _readStories,
        viewedItems: _viewedItems,
        threatBookmarks: threatBookmarks ?? const {},
        threatReadIds: threatReadIds ?? const {},
        gamification: gamification,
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
    if (payload.readStories.isNotEmpty) {
      _readStories.addAll(payload.readStories);
    }
    if (payload.viewedItems.isNotEmpty) {
      _viewedItems.addAll(payload.viewedItems);
    }
    if (payload.displayName != null && payload.displayName!.isNotEmpty) {
      _displayName = payload.displayName!;
    }
    if (payload.avatarPresetId != null && payload.avatarPresetId!.isNotEmpty) {
      _avatarPresetId = payload.avatarPresetId;
    }

    final resolvedTheme = CyberelleThemeRegistry.tryParseId(payload.themeId) ??
        CyberelleThemeRegistry.tryParseId(payload.skin) ??
        (payload.themeMode == 'dark'
            ? CyberelleThemeId.instaDark
            : CyberelleThemeId.instaLight);
    final resolvedFont = payload.fontStyle != null
        ? NexaryxFontStyle.fromName(payload.fontStyle)
        : null;

    notifyListeners();
    await Future.wait([
      _repository.saveCompleted(_completed),
      _repository.saveIgnored(_ignored),
      _repository.saveBookmarks(_bookmarks),
      if (payload.readStories.isNotEmpty) _repository.saveReadStories(_readStories),
      if (payload.viewedItems.isNotEmpty) _repository.saveViewed(_viewedItems),
      if (payload.displayName != null && payload.displayName!.isNotEmpty)
        _repository.saveDisplayName(_displayName),
      if (payload.avatarPresetId != null && payload.avatarPresetId!.isNotEmpty)
        _repository.saveAvatarPresetId(_avatarPresetId),
      _themeController.applyImportedAppearance(
        isAr: payload.language != 'en',
        themeId: resolvedTheme,
        fontStyle: resolvedFont,
      ),
    ]);
    onLearningChanged?.call();
    return true;
  }

  Future<void> resetProgress() async {
    _completed.clear();
    _ignored.clear();
    _viewedItems.clear();
    _recentItemIds.clear();
    notifyListeners();
    await Future.wait([
      _repository.saveCompleted(_completed),
      _repository.saveIgnored(_ignored),
      _repository.saveViewed(_viewedItems),
      _repository.saveRecent(_recentItemIds),
    ]);
  }

  static String _themeModeName(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
  }
}
