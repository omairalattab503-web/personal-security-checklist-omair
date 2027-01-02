import 'dart:async';

import 'package:flutter/foundation.dart';

import 'cloudinary_media_service.dart';
import 'post_bookmarks_repository.dart';
import 'publishing_models.dart';
import 'publishing_repository.dart';

enum PostsLoadStatus {
  initial,
  loading,
  ready,
  loadingMore,
  offline,
  error,
}

/// Manages CYBERELLE's dynamically published content feed, taxonomy filters,
/// bounded offline cache, account-scoped bookmarks, and private media gateway.
class DynamicPostsController extends ChangeNotifier {
  DynamicPostsController({
    PublishingGateway? gateway,
    PrivateMediaGateway? privateMediaGateway,
    PublishingLocalCache? cache,
    PostBookmarksRepository? bookmarksRepository,
    this.pageSize = 15,
    this.searchDebounce = const Duration(milliseconds: 350),
  })  : _gateway = gateway ?? const NoopPublishingGateway(),
        _privateMediaGateway =
            privateMediaGateway ?? const NoopPrivateMediaGateway(),
        _cache = cache ?? PublishingLocalCache(),
        _bookmarksRepo = bookmarksRepository ?? PostBookmarksRepository();

  final PublishingGateway _gateway;
  final PrivateMediaGateway _privateMediaGateway;
  final PublishingLocalCache _cache;
  final PostBookmarksRepository _bookmarksRepo;
  final int pageSize;
  final Duration searchDebounce;

  PostsLoadStatus _status = PostsLoadStatus.initial;
  PublicPlatformSettings _settings = const PublicPlatformSettings();
  List<PublishedPost> _posts = const [];
  List<PublishedPost> _featuredPosts = const [];
  List<PublishingCategory> _categories = const [];
  List<PublishingTag> _tags = const [];
  Set<String> _bookmarkedIds = <String>{};
  Object? _cursor;
  bool _hasMore = false;
  bool _isOfflineFallback = false;
  PublishingFailure? _lastError;
  DateTime? _lastSyncedAt;

  // Filters
  String _searchQuery = '';
  String? _selectedCategoryId;
  String? _selectedTagId;
  PublishedContentType? _selectedContentType;
  bool _savedOnly = false;
  Timer? _searchTimer;

  // Account sync state for post bookmarks
  String? _activeUid;
  bool _syncEnabled = false;
  int _fetchEpoch = 0;
  bool _disposed = false;

  PublishingGateway get gateway => _gateway;
  PrivateMediaGateway get privateMediaGateway => _privateMediaGateway;
  bool get isAvailable => _gateway.isAvailable;
  PostsLoadStatus get status => _status;
  PublicPlatformSettings get settings => _settings;
  List<PublishedPost> get allLoadedPosts => _posts;
  List<PublishedPost> get featuredPosts => _featuredPosts;
  List<PublishingCategory> get categories => _categories.isNotEmpty
      ? _categories
      : PublishingCategory.defaultFallbackCategories;
  List<PublishingCategory> get remoteCategories => _categories;
  List<PublishingTag> get tags => _tags;
  Set<String> get bookmarkedPostIds => Set.unmodifiable(_bookmarkedIds);
  bool get hasMore => _hasMore;
  bool get isOfflineFallback => _isOfflineFallback;
  PublishingFailure? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get selectedTagId => _selectedTagId;
  PublishedContentType? get selectedContentType => _selectedContentType;
  bool get savedOnly => _savedOnly;

  bool isBookmarked(String postId) => _bookmarkedIds.contains(postId);

  PublishingCategory? categoryById(String id) {
    for (final cat in categories) {
      if (cat.id == id || cat.slug == id) return cat;
    }
    return null;
  }

  PublishingTag? tagById(String id) {
    for (final tag in _tags) {
      if (tag.id == id || tag.slug == id) return tag;
    }
    return null;
  }

  /// Client-side search & saved-only refinement applied over the current loaded page(s).
  List<PublishedPost> get filteredPosts {
    final q = _searchQuery.trim().toLowerCase();
    return _posts.where((p) {
      if (_savedOnly && !_bookmarkedIds.contains(p.id)) return false;
      if (_selectedCategoryId != null &&
          _selectedCategoryId!.isNotEmpty &&
          p.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_selectedTagId != null &&
          _selectedTagId!.isNotEmpty &&
          !p.tagIds.contains(_selectedTagId)) {
        return false;
      }
      if (_selectedContentType != null &&
          p.contentType != _selectedContentType) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = [
        p.titleAr,
        p.titleEn,
        p.summaryAr,
        p.summaryEn,
        p.slug,
        p.authorDisplayName,
        ...p.tagIds,
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList(growable: false);
  }

  /// Coexistence helper: dynamic published articles only.
  List<PublishedPost> get publishedArticles => _posts
      .where((p) => p.contentType == PublishedContentType.article)
      .toList(growable: false);

  /// Coexistence helper: dynamic published stories deduplicated against
  /// existing curated local story IDs.
  List<PublishedPost> publishedStories(Iterable<String> localStoryIds) {
    final localSet = localStoryIds.map((e) => e.trim().toLowerCase()).toSet();
    return _posts.where((p) {
      if (p.contentType != PublishedContentType.story) return false;
      if (localSet.contains(p.id.toLowerCase())) return false;
      if (localSet.contains(p.slug.toLowerCase())) return false;
      return true;
    }).toList(growable: false);
  }

  /// Latest items for Home screen carousel (empty if publishing disabled).
  List<PublishedPost> latestForHome({int limit = 6}) {
    if (!_settings.publishingEnabled) return const [];
    final safe = limit.clamp(1, 10);
    return _posts.take(safe).toList(growable: false);
  }

  /// Loads cached public posts + scoped bookmarks immediately, then fetches
  /// fresh data asynchronously when backend is configured.
  Future<void> init({bool fetchRemote = true}) async {
    _bookmarkedIds = await _bookmarksRepo.loadLocal();
    final cached = await _cache.load();
    if (cached.hasPosts) {
      _posts = cached.posts;
      _categories = cached.categories;
      _tags = cached.tags;
      _lastSyncedAt = cached.lastSyncedAt;
      _status = PostsLoadStatus.ready;
      _notify();
    }
    if (fetchRemote && _gateway.isAvailable) {
      await refresh();
    } else if (_status == PostsLoadStatus.initial) {
      _status = PostsLoadStatus.ready;
      _notify();
    }
  }

  Future<void> refresh() async {
    if (!_gateway.isAvailable) {
      _status = PostsLoadStatus.ready;
      _notify();
      return;
    }

    final epoch = ++_fetchEpoch;
    _status = _posts.isEmpty ? PostsLoadStatus.loading : _status;
    _lastError = null;
    _notify();

    try {
      final results = await Future.wait([
        _gateway.fetchPublicSettings(),
        _gateway.fetchActiveCategories(),
        _gateway.fetchActiveTags(),
        _gateway.fetchPublishedPosts(
          limit: pageSize,
          categoryId: _selectedCategoryId,
          tagId: _selectedTagId,
          contentType: _selectedContentType,
        ),
        _gateway.fetchPublishedPosts(limit: 5, featuredOnly: true),
      ]);
      if (epoch != _fetchEpoch || _disposed) return;

      final settings = results[0] as PublicPlatformSettings;
      final cats = results[1] as List<PublishingCategory>;
      final tags = results[2] as List<PublishingTag>;
      final page = results[3] as PostsPageResult;
      final featured = results[4] as PostsPageResult;

      _settings = settings;
      _categories = cats;
      _tags = tags;
      _posts = page.posts;
      _cursor = page.cursor;
      _hasMore = page.hasMore;
      _featuredPosts =
          featured.posts.take(settings.featuredPostLimit).toList(growable: false);
      _isOfflineFallback = false;
      _lastError = null;
      _lastSyncedAt = DateTime.now().toUtc();
      _status = PostsLoadStatus.ready;

      final isUnfiltered = _selectedCategoryId == null &&
          _selectedTagId == null &&
          _selectedContentType == null;
      if (isUnfiltered) {
        await _cache.save(
          posts: _posts,
          categories: _categories,
          tags: _tags,
          syncedAt: _lastSyncedAt!,
        );
      }
      _notify();
    } on PublishingException catch (e) {
      if (epoch != _fetchEpoch || _disposed) return;
      _lastError = e.failure;
      if (_posts.isNotEmpty) {
        _isOfflineFallback = true;
        _status = e.failure == PublishingFailure.offline
            ? PostsLoadStatus.offline
            : PostsLoadStatus.ready;
      } else {
        _status = e.failure == PublishingFailure.offline
            ? PostsLoadStatus.offline
            : PostsLoadStatus.error;
      }
      _notify();
    } catch (_) {
      if (epoch != _fetchEpoch || _disposed) return;
      _lastError = PublishingFailure.unknown;
      _status = _posts.isNotEmpty ? PostsLoadStatus.ready : PostsLoadStatus.error;
      _isOfflineFallback = _posts.isNotEmpty;
      _notify();
    }
  }

  Future<void> loadMore() async {
    if (!_gateway.isAvailable ||
        !_hasMore ||
        _cursor == null ||
        _status == PostsLoadStatus.loadingMore ||
        _status == PostsLoadStatus.loading) {
      return;
    }
    final epoch = _fetchEpoch;
    _status = PostsLoadStatus.loadingMore;
    _notify();
    try {
      final page = await _gateway.fetchPublishedPosts(
        limit: pageSize,
        cursor: _cursor,
        categoryId: _selectedCategoryId,
        tagId: _selectedTagId,
        contentType: _selectedContentType,
      );
      if (epoch != _fetchEpoch || _disposed) return;
      final seen = _posts.map((p) => p.id).toSet();
      final merged = <PublishedPost>[
        ..._posts,
        for (final p in page.posts)
          if (seen.add(p.id)) p,
      ];
      _posts = List.unmodifiable(merged);
      _cursor = page.cursor;
      _hasMore = page.hasMore;
      _isOfflineFallback = false;
      _lastError = null;
      _status = PostsLoadStatus.ready;
      _notify();
    } on PublishingException catch (e) {
      if (epoch != _fetchEpoch || _disposed) return;
      _lastError = e.failure;
      _status = PostsLoadStatus.ready;
      _notify();
    } catch (_) {
      if (epoch != _fetchEpoch || _disposed) return;
      _lastError = PublishingFailure.unknown;
      _status = PostsLoadStatus.ready;
      _notify();
    }
  }

  void setSearchQuery(String query, {bool immediate = false}) {
    _searchTimer?.cancel();
    if (immediate) {
      _searchQuery = query;
      _notify();
      return;
    }
    _searchTimer = Timer(searchDebounce, () {
      _searchQuery = query;
      _notify();
    });
  }

  Future<void> applyFilters({
    String? categoryId,
    bool clearCategory = false,
    String? tagId,
    bool clearTag = false,
    PublishedContentType? contentType,
    bool clearContentType = false,
    bool? savedOnly,
  }) async {
    if (clearCategory) {
      _selectedCategoryId = null;
    } else if (categoryId != null) {
      _selectedCategoryId = categoryId.isEmpty ? null : categoryId;
    }

    if (clearTag) {
      _selectedTagId = null;
    } else if (tagId != null) {
      _selectedTagId = tagId.isEmpty ? null : tagId;
    }

    if (clearContentType) {
      _selectedContentType = null;
    } else if (contentType != null) {
      _selectedContentType = contentType;
    }

    if (savedOnly != null) {
      _savedOnly = savedOnly;
    }

    _fetchEpoch++;
    _cursor = null;
    _hasMore = false;
    _notify();

    if (_gateway.isAvailable && !(savedOnly == true && _posts.isNotEmpty)) {
      await refresh();
    }
  }

  Future<void> resetFilters() async {
    _fetchEpoch++;
    _searchTimer?.cancel();
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedTagId = null;
    _selectedContentType = null;
    _savedOnly = false;
    _cursor = null;
    _hasMore = false;
    _notify();
    if (_gateway.isAvailable) {
      await refresh();
    }
  }

  Future<void> toggleBookmark(String postId) async {
    final trimmed = postId.trim();
    if (trimmed.isEmpty) return;
    final next = Set<String>.from(_bookmarkedIds);
    if (!next.remove(trimmed)) {
      if (next.length >= PostBookmarksRepository.maxBookmarks) return;
      next.add(trimmed);
    }
    _bookmarkedIds = await _bookmarksRepo.saveLocal(next);
    _notify();

    if (_syncEnabled && _activeUid != null) {
      try {
        await _bookmarksRepo.pushToCloud(_activeUid!, _bookmarkedIds);
      } catch (_) {
        // Local bookmark stays safe; retried on next sync.
      }
    }
  }

  Future<void> reloadForAccountScope(
    String scopePrefix, {
    String? uid,
    bool syncEnabled = false,
  }) async {
    _fetchEpoch++;
    _privateMediaGateway.clearMemoryCache();
    _activeUid = uid;
    _syncEnabled = uid != null && syncEnabled;
    _bookmarksRepo.setScopePrefix(scopePrefix);
    _bookmarkedIds = await _bookmarksRepo.loadLocal();
    if (_syncEnabled && _activeUid != null) {
      try {
        _bookmarkedIds =
            await _bookmarksRepo.syncWithCloud(_activeUid!, _bookmarkedIds);
      } catch (_) {
        // Preserve local bookmarks cleanly on offline/error.
      }
    }
    _notify();
  }

  Future<PublishedPost?> resolvePostBySlug(String slug) async {
    final clean = slug.trim();
    if (clean.isEmpty) return null;
    for (final p in _posts) {
      if (p.slug == clean) return p;
    }
    if (!_gateway.isAvailable) return null;
    try {
      return await _gateway.fetchPostBySlug(clean);
    } catch (_) {
      return null;
    }
  }

  Future<List<PublishedPost>> loadRelated(
    PublishedPost post, {
    int limit = 4,
  }) async {
    final local = _posts.where((p) => p.id != post.id).toList();
    if (_gateway.isAvailable) {
      try {
        final remote = await _gateway.fetchRelatedPosts(post, limit: limit);
        if (remote.isNotEmpty) return remote;
      } catch (_) {
        // Fallback to loaded cache slice below.
      }
    }
    final sameCat = local.where((p) => p.categoryId == post.categoryId);
    final others = local.where((p) => p.categoryId != post.categoryId);
    return [...sameCat, ...others].take(limit).toList(growable: false);
  }

  void clearPrivateMediaCache() {
    _privateMediaGateway.clearMemoryCache();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _fetchEpoch++;
    _disposed = true;
    _searchTimer?.cancel();
    super.dispose();
  }
}
