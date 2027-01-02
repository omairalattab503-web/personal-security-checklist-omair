import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_models.dart';

/// Read-only gateway over non-PII `/public_notifications/{id}`.
abstract class NotificationInboxGateway {
  bool get isAvailable;

  Future<List<PublicNotificationItem>> fetchPublicNotifications({
    int limit = 30,
  });
}

class FirestoreNotificationInboxGateway implements NotificationInboxGateway {
  FirestoreNotificationInboxGateway({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  bool get isAvailable => true;

  @override
  Future<List<PublicNotificationItem>> fetchPublicNotifications({
    int limit = 30,
  }) async {
    final safeLimit = limit.clamp(1, 50);
    final snap = await _db
        .collection('public_notifications')
        .where('published', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(safeLimit)
        .get();
    final items = <PublicNotificationItem>[];
    for (final doc in snap.docs) {
      final parsed = PublicNotificationItem.tryFromMap(doc.id, doc.data());
      if (parsed != null) items.add(parsed);
    }
    return List.unmodifiable(items);
  }
}

class NoopNotificationInboxGateway implements NotificationInboxGateway {
  const NoopNotificationInboxGateway();

  @override
  bool get isAvailable => false;

  @override
  Future<List<PublicNotificationItem>> fetchPublicNotifications({
    int limit = 30,
  }) async =>
      const [];
}

/// Account-scoped bounded SharedPreferences store for notification preferences,
/// read IDs, and offline public notification cache.
class NotificationLocalStore {
  static const int maxCachedItems = 40;
  static const int maxReadIds = 200;

  static String _prefsKey(String scopePrefix) => '${scopePrefix}m8_notif_prefs_v1';
  static String _readKey(String scopePrefix) => '${scopePrefix}m8_notif_read_ids_v1';
  static String _cacheKey(String scopePrefix) => '${scopePrefix}m8_notif_inbox_cache_v1';

  Future<NotificationPreferences> loadPreferences(String scopePrefix) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return NotificationPreferences.decode(
        prefs.getString(_prefsKey(scopePrefix)),
      );
    } catch (_) {
      return const NotificationPreferences();
    }
  }

  Future<void> savePreferences(
    String scopePrefix,
    NotificationPreferences value,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey(scopePrefix), value.encode());
    } catch (_) {
      // Non-fatal
    }
  }

  Future<Set<String>> loadReadIds(String scopePrefix) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_readKey(scopePrefix));
      return list == null ? <String>{} : list.take(maxReadIds).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> saveReadIds(String scopePrefix, Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bounded = ids.take(maxReadIds).toList(growable: false);
      await prefs.setStringList(_readKey(scopePrefix), bounded);
    } catch (_) {
      // Non-fatal
    }
  }

  Future<List<PublicNotificationItem>> loadCachedInbox(
    String scopePrefix,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(scopePrefix));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final out = <PublicNotificationItem>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final parsed = PublicNotificationItem.tryFromMap(
            (item['id'] ?? '').toString(),
            item,
          );
          if (parsed != null) out.add(parsed);
        }
      }
      return List.unmodifiable(out);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCachedInbox(
    String scopePrefix,
    List<PublicNotificationItem> items,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bounded = items
          .take(maxCachedItems)
          .map((e) => e.toCacheJson())
          .toList(growable: false);
      await prefs.setString(_cacheKey(scopePrefix), jsonEncode(bounded));
    } catch (_) {
      // Non-fatal
    }
  }
}
