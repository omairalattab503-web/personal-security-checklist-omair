import 'dart:convert';

import 'bundle_models.dart';

class ProgressStats {
  const ProgressStats({
    required this.done,
    required this.total,
    required this.ignored,
  });

  final int done;
  final int total;
  final int ignored;

  int get percent => total == 0 ? 0 : ((done * 100) / total).round();
}

class RecommendedStep {
  const RecommendedStep({
    required this.section,
    required this.item,
  });

  final SecuritySection section;
  final ChecklistItem item;
}

class SearchItemHit {
  const SearchItemHit({
    required this.section,
    required this.item,
  });

  final SecuritySection section;
  final ChecklistItem item;
}

class BackupPayload {
  const BackupPayload({
    required this.completed,
    required this.ignored,
    required this.bookmarks,
    required this.language,
    required this.themeMode,
    this.skin,
    this.themeId,
    this.fontStyle,
    this.displayName,
    this.avatarPresetId,
    this.readStories = const {},
    this.viewedItems = const {},
    this.threatBookmarks = const {},
    this.threatReadIds = const {},
    this.gamification,
  });

  final Map<String, bool> completed;
  final Map<String, bool> ignored;
  final Set<String> bookmarks;
  final String language;
  final String themeMode;
  /// Legacy-safe 4-theme identifier (`instaLight`, `instaDark`, `auroraViolet`,
  /// `obsidianGold`) preserved for backward compatibility with older versions.
  final String? skin;
  /// Optional additive 20-theme identifier (`CyberelleThemeId.name`).
  final String? themeId;
  final String? fontStyle;
  /// Optional v2 Tier 2 fields (excluded: all Tier 1 sensitive data!).
  final String? displayName;
  final String? avatarPresetId;
  final Set<String> readStories;
  final Set<String> viewedItems;
  final Set<String> threatBookmarks;
  final Set<String> threatReadIds;
  final Map<String, dynamic>? gamification;
}

/// Validates and serializes NEXARYX / CYBERELLE user progress backups (JSON).
///
/// Backward-compatible **v2** format:
/// - Reads both `version: 1` and `version: 2` backups seamlessly.
/// - Emits `version: 2` with additive Tier 2 sections while keeping all v1
///   fields (`completed`, `ignored`, `bookmarks`, `skin`, `themeId`,
///   `fontStyle`, `language`, `themeMode`) intact.
/// - **Strictly excludes all Tier 1 sensitive data** (BASIRAH chats, API keys,
///   analysis history, Cyber SOS incidents, trusted contacts, DEK).
class BackupCodec {
  static const maxBytes = 512000;
  static const maxCollectionItems = 2000;
  static const maxIdLength = 200;
  static final _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  static bool _isValidId(Object? value) {
    return value is String &&
        value.isNotEmpty &&
        value.length <= maxIdLength &&
        !_controlChars.hasMatch(value);
  }

  static Set<String>? _decodeIdSet(Object? raw) {
    if (raw == null) return <String>{};
    if (raw is! List || raw.length > maxCollectionItems) return null;
    final out = <String>{};
    for (final id in raw) {
      if (!_isValidId(id)) return null;
      out.add(id as String);
    }
    return out;
  }

  static String encode(BackupPayload payload, {int version = 2}) {
    final map = <String, dynamic>{
      'app': 'nexaryx-security',
      'version': version,
      'language': payload.language,
      'themeMode': payload.themeMode,
      if (payload.skin != null) 'skin': payload.skin,
      if (payload.themeId != null) 'themeId': payload.themeId,
      if (payload.fontStyle != null) 'fontStyle': payload.fontStyle,
      if (version >= 2 && payload.displayName != null)
        'displayName': payload.displayName,
      if (version >= 2 &&
          payload.avatarPresetId != null &&
          payload.avatarPresetId!.isNotEmpty)
        'avatarPresetId': payload.avatarPresetId,
      'completed': payload.completed.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList()
        ..sort(),
      'ignored': payload.ignored.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList()
        ..sort(),
      'bookmarks': payload.bookmarks.toList()..sort(),
      if (version >= 2) ...{
        'readStories': payload.readStories.toList()..sort(),
        'viewedItems': payload.viewedItems.toList()..sort(),
        'threatBookmarks': payload.threatBookmarks.toList()..sort(),
        'threatReadIds': payload.threatReadIds.toList()..sort(),
        if (payload.gamification != null) 'gamification': payload.gamification,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  static BackupPayload? tryDecode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.length > maxBytes) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['app'] != 'nexaryx-security') return null;

      final completed = <String, bool>{};
      final rawCompleted = decoded['completed'];
      if (rawCompleted is List) {
        if (rawCompleted.length > maxCollectionItems) return null;
        for (final id in rawCompleted) {
          if (!_isValidId(id)) return null;
          completed[id as String] = true;
        }
      } else if (rawCompleted is Map) {
        if (rawCompleted.length > maxCollectionItems) return null;
        for (final entry in rawCompleted.entries) {
          if (!_isValidId(entry.key)) return null;
          if (entry.value == true) {
            completed[entry.key as String] = true;
          }
        }
      } else {
        return null;
      }

      final ignored = <String, bool>{};
      final rawIgnored = decoded['ignored'];
      if (rawIgnored is List) {
        if (rawIgnored.length > maxCollectionItems) return null;
        for (final id in rawIgnored) {
          if (!_isValidId(id)) return null;
          ignored[id as String] = true;
          completed.remove(id);
        }
      } else if (rawIgnored is Map) {
        if (rawIgnored.length > maxCollectionItems) return null;
        for (final entry in rawIgnored.entries) {
          if (!_isValidId(entry.key)) return null;
          if (entry.value == true) {
            ignored[entry.key as String] = true;
            completed.remove(entry.key as String);
          }
        }
      } else {
        return null;
      }

      final bookmarks = _decodeIdSet(decoded['bookmarks']);
      if (bookmarks == null) return null;
      final readStories = _decodeIdSet(decoded['readStories']);
      if (readStories == null) return null;
      final viewedItems = _decodeIdSet(decoded['viewedItems']);
      if (viewedItems == null) return null;
      final threatBookmarks = _decodeIdSet(decoded['threatBookmarks']);
      if (threatBookmarks == null) return null;
      final threatReadIds = _decodeIdSet(decoded['threatReadIds']);
      if (threatReadIds == null) return null;

      final lang = decoded['language'] == 'en' ? 'en' : 'ar';
      final theme = switch (decoded['themeMode']) {
        'light' => 'light',
        'system' => 'system',
        _ => 'dark',
      };

      String? safeDisplayName;
      if (decoded['displayName'] is String) {
        final cleaned = (decoded['displayName'] as String)
            .replaceAll(_controlChars, '')
            .trim();
        safeDisplayName =
            cleaned.length <= 60 ? cleaned : cleaned.substring(0, 60);
      }

      Map<String, dynamic>? gamification;
      if (decoded['gamification'] is Map) {
        gamification = Map<String, dynamic>.from(decoded['gamification'] as Map);
      }

      String? safeAvatarPresetId;
      if (decoded['avatarPresetId'] is String) {
        final rawAvatar = (decoded['avatarPresetId'] as String).trim();
        if (rawAvatar.isNotEmpty &&
            rawAvatar.length <= 40 &&
            !_controlChars.hasMatch(rawAvatar)) {
          safeAvatarPresetId = rawAvatar;
        }
      }

      return BackupPayload(
        completed: completed,
        ignored: ignored,
        bookmarks: bookmarks,
        language: lang,
        themeMode: theme,
        skin: decoded['skin'] is String ? decoded['skin'] as String : null,
        themeId:
            decoded['themeId'] is String ? decoded['themeId'] as String : null,
        fontStyle:
            decoded['fontStyle'] is String ? decoded['fontStyle'] as String : null,
        displayName: safeDisplayName,
        avatarPresetId: safeAvatarPresetId,
        readStories: readStories,
        viewedItems: viewedItems,
        threatBookmarks: threatBookmarks,
        threatReadIds: threatReadIds,
        gamification: gamification,
      );
    } catch (_) {
      return null;
    }
  }
}
