import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloudinary_media_service.dart';
import 'publishing_models.dart';

/// Read-only gateway over CYBERELLE's public `/public_posts` Firestore projection.
///
/// Security boundary:
/// - **Zero writes** to `/public_posts`, `/posts`, `/categories`, `/tags`, or `/platform_settings`.
/// - Every `/public_posts` query strictly includes `status == 'published'` and
///   `visibility == 'public'`, matching `firestore.rules`.
/// - Raw editorial `/posts` is strictly staff-only and never queried by mobile.
/// - Every `/categories` and `/tags` query strictly filters `active == true`.
abstract class PublishingGateway {
  bool get isAvailable;

  Future<PublicPlatformSettings> fetchPublicSettings();

  Future<List<PublishingCategory>> fetchActiveCategories();

  Future<List<PublishingTag>> fetchActiveTags();

  Future<PostsPageResult> fetchPublishedPosts({
    int limit = 15,
    Object? cursor,
    String? categoryId,
    String? tagId,
    PublishedContentType? contentType,
    bool featuredOnly = false,
  });

  Future<PublishedPost?> fetchPostBySlug(String slug);

  Future<PublishedPost?> fetchPostById(String postId);

  Future<List<PublishedPost>> fetchRelatedPosts(
    PublishedPost post, {
    int limit = 4,
  });
}

/// Production Firestore implementation reusing `FirebaseFirestore.instance`.
class FirestorePublishingRepository implements PublishingGateway {
  FirestorePublishingRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  PublishingException _mapError(Object err) {
    if (err is FirebaseException) {
      return switch (err.code) {
        'permission-denied' =>
          const PublishingException(PublishingFailure.permissionDenied),
        'unauthenticated' =>
          const PublishingException(PublishingFailure.sessionExpired),
        'unavailable' || 'deadline-exceeded' =>
          const PublishingException(PublishingFailure.offline),
        'failed-precondition' =>
          const PublishingException(PublishingFailure.indexMissing),
        _ => const PublishingException(PublishingFailure.unknown),
      };
    }
    return const PublishingException(PublishingFailure.unknown);
  }

  Query<Map<String, dynamic>> _basePublicPostsQuery() {
    return _db
        .collection('public_posts')
        .where('status', isEqualTo: 'published')
        .where('visibility', isEqualTo: 'public');
  }

  @override
  bool get isAvailable => true;

  @override
  Future<PublicPlatformSettings> fetchPublicSettings() async {
    try {
      final snap = await _db.collection('platform_settings').doc('public').get();
      return PublicPlatformSettings.fromMap(snap.data());
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<PublishingCategory>> fetchActiveCategories() async {
    try {
      final snap = await _db
          .collection('categories')
          .where('active', isEqualTo: true)
          .limit(50)
          .get();
      final out = <PublishingCategory>[];
      for (final doc in snap.docs) {
        final parsed = PublishingCategory.tryFromMap(doc.id, doc.data());
        if (parsed != null) out.add(parsed);
      }
      out.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return List.unmodifiable(out);
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<PublishingTag>> fetchActiveTags() async {
    try {
      final snap = await _db
          .collection('tags')
          .where('active', isEqualTo: true)
          .limit(100)
          .get();
      final out = <PublishingTag>[];
      for (final doc in snap.docs) {
        final parsed = PublishingTag.tryFromMap(doc.id, doc.data());
        if (parsed != null) out.add(parsed);
      }
      out.sort((a, b) => b.postCount.compareTo(a.postCount));
      return List.unmodifiable(out);
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<PostsPageResult> fetchPublishedPosts({
    int limit = 15,
    Object? cursor,
    String? categoryId,
    String? tagId,
    PublishedContentType? contentType,
    bool featuredOnly = false,
  }) async {
    final safeLimit = limit.clamp(1, 30);
    try {
      var query = _basePublicPostsQuery();
      if (featuredOnly) {
        query = query.where('featured', isEqualTo: true);
      } else if (categoryId != null && categoryId.isNotEmpty) {
        query = query.where('categoryId', isEqualTo: categoryId);
      } else if (tagId != null && tagId.isNotEmpty) {
        query = query.where('tagIds', arrayContains: tagId);
      } else if (contentType != null) {
        query = query.where('contentType', isEqualTo: contentType.wireValue);
      }
      query = query.orderBy('publishedAt', descending: true);
      if (cursor is DocumentSnapshot<Map<String, dynamic>>) {
        query = query.startAfterDocument(cursor);
      }
      final snap = await query.limit(safeLimit).get();
      final now = DateTime.now().toUtc();
      final posts = <PublishedPost>[];
      for (final doc in snap.docs) {
        final parsed = PublishedPost.tryFromMap(doc.id, doc.data(), now: now);
        if (parsed != null) posts.add(parsed);
      }
      final hasMore = snap.docs.length == safeLimit;
      final nextCursor = snap.docs.isNotEmpty ? snap.docs.last : null;
      return PostsPageResult(
        posts: List.unmodifiable(posts),
        cursor: hasMore ? nextCursor : null,
        hasMore: hasMore,
      );
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<PublishedPost?> fetchPostBySlug(String slug) async {
    final clean = sanitizeRemoteText(slug, maxLength: 160);
    if (clean.isEmpty) return null;
    try {
      final snap = await _basePublicPostsQuery()
          .where('slug', isEqualTo: clean)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      final doc = snap.docs.first;
      return PublishedPost.tryFromMap(doc.id, doc.data());
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<PublishedPost?> fetchPostById(String postId) async {
    final clean = sanitizeRemoteText(postId, maxLength: 128);
    if (clean.isEmpty) return null;
    try {
      final snap = await _db.collection('public_posts').doc(clean).get();
      if (!snap.exists || snap.data() == null) return null;
      return PublishedPost.tryFromMap(snap.id, snap.data()!);
    } on FirebaseException catch (e) {
      throw _mapError(e);
    } catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<PublishedPost>> fetchRelatedPosts(
    PublishedPost post, {
    int limit = 4,
  }) async {
    final safeLimit = limit.clamp(1, 10);
    final res = await fetchPublishedPosts(
      limit: safeLimit + 1,
      categoryId: post.categoryId.isNotEmpty ? post.categoryId : null,
    );
    return res.posts
        .where((p) => p.id != post.id)
        .take(safeLimit)
        .toList(growable: false);
  }
}

class PublishingCacheSnapshot {
  const PublishingCacheSnapshot({
    this.posts = const [],
    this.categories = const [],
    this.tags = const [],
    this.lastSyncedAt,
  });

  final List<PublishedPost> posts;
  final List<PublishingCategory> categories;
  final List<PublishingTag> tags;
  final DateTime? lastSyncedAt;

  bool get hasPosts => posts.isNotEmpty;
}

/// Bounded offline cache in `SharedPreferences` strictly for public,
/// non-sensitive published content. Never caches private signed URLs.
class PublishingLocalCache {
  static const int maxCachedPosts = 30;
  static const _kPosts = 'nx_pub_posts_cache_v1';
  static const _kCategories = 'nx_pub_categories_cache_v1';
  static const _kTags = 'nx_pub_tags_cache_v1';
  static const _kSyncedAt = 'nx_pub_synced_at_v1';

  Future<PublishingCacheSnapshot> load({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final postsRaw = prefs.getString(_kPosts);
      final catsRaw = prefs.getString(_kCategories);
      final tagsRaw = prefs.getString(_kTags);
      final syncedRaw = prefs.getString(_kSyncedAt);

      final posts = <PublishedPost>[];
      if (postsRaw != null && postsRaw.isNotEmpty) {
        final list = jsonDecode(postsRaw);
        if (list is List) {
          for (final item in list) {
            if (item is Map<String, dynamic>) {
              final parsed = PublishedPost.fromCacheJson(item, now: now);
              if (parsed != null) posts.add(parsed);
            }
          }
        }
      }

      final categories = <PublishingCategory>[];
      if (catsRaw != null && catsRaw.isNotEmpty) {
        final list = jsonDecode(catsRaw);
        if (list is List) {
          for (final item in list) {
            if (item is Map<String, dynamic>) {
              final parsed = PublishingCategory.tryFromMap(
                (item['id'] ?? '').toString(),
                item,
              );
              if (parsed != null) categories.add(parsed);
            }
          }
        }
      }

      final tags = <PublishingTag>[];
      if (tagsRaw != null && tagsRaw.isNotEmpty) {
        final list = jsonDecode(tagsRaw);
        if (list is List) {
          for (final item in list) {
            if (item is Map<String, dynamic>) {
              final parsed = PublishingTag.tryFromMap(
                (item['id'] ?? '').toString(),
                item,
              );
              if (parsed != null) tags.add(parsed);
            }
          }
        }
      }

      return PublishingCacheSnapshot(
        posts: List.unmodifiable(posts),
        categories: List.unmodifiable(categories),
        tags: List.unmodifiable(tags),
        lastSyncedAt:
            syncedRaw == null ? null : DateTime.tryParse(syncedRaw)?.toUtc(),
      );
    } catch (_) {
      return const PublishingCacheSnapshot();
    }
  }

  Future<void> save({
    required List<PublishedPost> posts,
    List<PublishingCategory>? categories,
    List<PublishingTag>? tags,
    required DateTime syncedAt,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final safePosts = posts
          .take(maxCachedPosts)
          .where((p) => !CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(
                p.coverUrls?.card800,
              ))
          .map((p) => p.toCacheJson())
          .toList(growable: false);
      await prefs.setString(_kPosts, jsonEncode(safePosts));
      await prefs.setString(_kSyncedAt, syncedAt.toUtc().toIso8601String());
      if (categories != null) {
        await prefs.setString(
          _kCategories,
          jsonEncode(categories.map((c) => c.toCacheJson()).toList()),
        );
      }
      if (tags != null) {
        await prefs.setString(
          _kTags,
          jsonEncode(tags.map((t) => t.toCacheJson()).toList()),
        );
      }
    } catch (_) {
      // Cache persistence failure never breaks live browsing.
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_kPosts),
      prefs.remove(_kCategories),
      prefs.remove(_kTags),
      prefs.remove(_kSyncedAt),
    ]);
  }
}

/// Safe offline no-op gateway when Firebase is unconfigured.
class NoopPublishingGateway implements PublishingGateway {
  const NoopPublishingGateway();

  @override
  bool get isAvailable => false;

  @override
  Future<PublicPlatformSettings> fetchPublicSettings() async =>
      const PublicPlatformSettings(publishingEnabled: false);

  @override
  Future<List<PublishingCategory>> fetchActiveCategories() async => const [];

  @override
  Future<List<PublishingTag>> fetchActiveTags() async => const [];

  @override
  Future<PostsPageResult> fetchPublishedPosts({
    int limit = 15,
    Object? cursor,
    String? categoryId,
    String? tagId,
    PublishedContentType? contentType,
    bool featuredOnly = false,
  }) async =>
      const PostsPageResult(posts: [], hasMore: false);

  @override
  Future<PublishedPost?> fetchPostBySlug(String slug) async => null;

  @override
  Future<PublishedPost?> fetchPostById(String postId) async => null;

  @override
  Future<List<PublishedPost>> fetchRelatedPosts(
    PublishedPost post, {
    int limit = 4,
  }) async =>
      const [];
}

/// Deterministic in-memory gateway strictly for automated tests and CI screenshots.
class InMemoryPublishingGateway implements PublishingGateway {
  InMemoryPublishingGateway({
    List<PublishedPost> posts = const [],
    List<PublishingCategory> categories = const [],
    List<PublishingTag> tags = const [],
    this.settings = const PublicPlatformSettings(),
    this.failWith,
  })  : _posts = List.from(posts),
        _categories = List.from(categories),
        _tags = List.from(tags);

  final List<PublishedPost> _posts;
  final List<PublishingCategory> _categories;
  final List<PublishingTag> _tags;
  PublicPlatformSettings settings;
  PublishingFailure? failWith;
  int fetchPostsCalls = 0;

  void _checkFailure() {
    if (failWith != null) {
      throw PublishingException(failWith!);
    }
  }

  @override
  bool get isAvailable => true;

  @override
  Future<PublicPlatformSettings> fetchPublicSettings() async {
    _checkFailure();
    return settings;
  }

  @override
  Future<List<PublishingCategory>> fetchActiveCategories() async {
    _checkFailure();
    final sorted = [..._categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return List.unmodifiable(sorted);
  }

  @override
  Future<List<PublishingTag>> fetchActiveTags() async {
    _checkFailure();
    return List.unmodifiable(_tags);
  }

  @override
  Future<PostsPageResult> fetchPublishedPosts({
    int limit = 15,
    Object? cursor,
    String? categoryId,
    String? tagId,
    PublishedContentType? contentType,
    bool featuredOnly = false,
  }) async {
    fetchPostsCalls++;
    _checkFailure();
    final filtered = _posts.where((p) {
      if (featuredOnly && !p.featured) return false;
      if (categoryId != null && categoryId.isNotEmpty && p.categoryId != categoryId) {
        return false;
      }
      if (tagId != null && tagId.isNotEmpty && !p.tagIds.contains(tagId)) {
        return false;
      }
      if (contentType != null && p.contentType != contentType) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    final start = cursor is int ? cursor : 0;
    if (start >= filtered.length) {
      return const PostsPageResult(posts: [], hasMore: false);
    }
    final safeLimit = limit.clamp(1, 30);
    final end = (start + safeLimit).clamp(0, filtered.length);
    final page = filtered.sublist(start, end);
    final hasMore = end < filtered.length;
    return PostsPageResult(
      posts: List.unmodifiable(page),
      cursor: hasMore ? end : null,
      hasMore: hasMore,
    );
  }

  @override
  Future<PublishedPost?> fetchPostBySlug(String slug) async {
    _checkFailure();
    for (final p in _posts) {
      if (p.slug == slug) return p;
    }
    return null;
  }

  @override
  Future<PublishedPost?> fetchPostById(String postId) async {
    _checkFailure();
    for (final p in _posts) {
      if (p.id == postId) return p;
    }
    return null;
  }

  @override
  Future<List<PublishedPost>> fetchRelatedPosts(
    PublishedPost post, {
    int limit = 4,
  }) async {
    _checkFailure();
    final sameCat = _posts
        .where((p) => p.id != post.id && p.categoryId == post.categoryId);
    final others = _posts
        .where((p) => p.id != post.id && p.categoryId != post.categoryId);
    return [...sameCat, ...others].take(limit).toList(growable: false);
  }
}
