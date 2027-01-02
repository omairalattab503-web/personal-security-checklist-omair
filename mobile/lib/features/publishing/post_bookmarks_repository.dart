import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cloud persistence contract matching `/users/{uid}/private/post_bookmarks`
/// in `firestore.rules` (Phase 04 M2).
abstract class PostBookmarksCloudGateway {
  bool get isAvailable;

  Future<Set<String>> fetchBookmarks(String uid);

  Future<void> saveBookmarks(String uid, Set<String> postIds);
}

class FirestorePostBookmarksGateway implements PostBookmarksCloudGateway {
  FirestorePostBookmarksGateway({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _docRef(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('private')
      .doc('post_bookmarks');

  @override
  bool get isAvailable => true;

  @override
  Future<Set<String>> fetchBookmarks(String uid) async {
    final snap = await _docRef(uid).get();
    final raw = snap.data()?['postIds'];
    if (raw is! List) return <String>{};
    final out = <String>{};
    for (final id in raw) {
      if (id is String && id.isNotEmpty) {
        out.add(id);
        if (out.length >= PostBookmarksRepository.maxBookmarks) break;
      }
    }
    return out;
  }

  @override
  Future<void> saveBookmarks(String uid, Set<String> postIds) async {
    final bounded = (postIds.where((s) => s.isNotEmpty).toList()..sort())
        .take(PostBookmarksRepository.maxBookmarks)
        .toList(growable: false);
    await _docRef(uid).set({
      'schemaVersion': 1,
      'postIds': bounded,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

class NoopPostBookmarksCloudGateway implements PostBookmarksCloudGateway {
  const NoopPostBookmarksCloudGateway();

  @override
  bool get isAvailable => false;

  @override
  Future<Set<String>> fetchBookmarks(String uid) async => <String>{};

  @override
  Future<void> saveBookmarks(String uid, Set<String> postIds) async {}
}

class InMemoryPostBookmarksCloudGateway implements PostBookmarksCloudGateway {
  final Map<String, Set<String>> _store = {};
  final Map<String, Map<String, dynamic>> lastEncodedPayload = {};
  int saveCount = 0;

  Set<String> peek(String uid) => Set.unmodifiable(_store[uid] ?? const {});

  void seed(String uid, Set<String> ids) {
    _store[uid] = Set<String>.from(ids);
  }

  @override
  bool get isAvailable => true;

  @override
  Future<Set<String>> fetchBookmarks(String uid) async =>
      Set<String>.from(_store[uid] ?? const {});

  @override
  Future<void> saveBookmarks(String uid, Set<String> postIds) async {
    saveCount++;
    final bounded = (postIds.where((s) => s.isNotEmpty).toList()..sort())
        .take(PostBookmarksRepository.maxBookmarks)
        .toList(growable: false);
    _store[uid] = bounded.toSet();
    lastEncodedPayload[uid] = {
      'schemaVersion': 1,
      'postIds': bounded,
    };
  }
}

/// Account-scoped local + optional cloud repository for dynamic post bookmarks.
///
/// Separate from legacy `nx_bookmarks_v1` so existing lesson/guide/story
/// bookmarks remain 100% untouched.
class PostBookmarksRepository {
  PostBookmarksRepository({
    String scopePrefix = '',
    PostBookmarksCloudGateway? cloudGateway,
  })  : _scopePrefix = scopePrefix,
        _cloudGateway = cloudGateway ?? const NoopPostBookmarksCloudGateway();

  static const int maxBookmarks = 300;
  static const String _baseKey = 'nx_post_bookmarks_v1';

  String _scopePrefix;
  final PostBookmarksCloudGateway _cloudGateway;

  String get scopePrefix => _scopePrefix;
  void setScopePrefix(String prefix) => _scopePrefix = prefix;
  String get _storageKey =>
      _scopePrefix.isEmpty ? _baseKey : '$_scopePrefix$_baseKey';

  Future<Set<String>> loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? const [];
    return raw
        .where((id) => id.isNotEmpty)
        .take(maxBookmarks)
        .toSet();
  }

  Future<Set<String>> saveLocal(Set<String> postIds) async {
    final prefs = await SharedPreferences.getInstance();
    final bounded = (postIds.where((id) => id.isNotEmpty).toList()..sort())
        .take(maxBookmarks)
        .toList(growable: false);
    await prefs.setStringList(_storageKey, bounded);
    return bounded.toSet();
  }

  Future<Set<String>> syncWithCloud(String uid, Set<String> localIds) async {
    if (!_cloudGateway.isAvailable || uid.trim().isEmpty) return localIds;
    final remote = await _cloudGateway.fetchBookmarks(uid);
    final merged = <String>{...localIds, ...remote};
    final bounded = await saveLocal(merged);
    await _cloudGateway.saveBookmarks(uid, bounded);
    return bounded;
  }

  Future<void> pushToCloud(String uid, Set<String> postIds) async {
    if (!_cloudGateway.isAvailable || uid.trim().isEmpty) return;
    await _cloudGateway.saveBookmarks(uid, postIds);
  }
}
