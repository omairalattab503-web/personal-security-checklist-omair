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
}

/// Validates and serializes NEXARYX user progress backups (JSON).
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

  static String encode(BackupPayload payload) {
    final map = <String, dynamic>{
      'app': 'nexaryx-security',
      'version': 1,
      'language': payload.language,
      'themeMode': payload.themeMode,
      if (payload.skin != null) 'skin': payload.skin,
      if (payload.themeId != null) 'themeId': payload.themeId,
      if (payload.fontStyle != null) 'fontStyle': payload.fontStyle,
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

      final bookmarks = <String>{};
      final rawBookmarks = decoded['bookmarks'];
      if (rawBookmarks is List) {
        if (rawBookmarks.length > maxCollectionItems) return null;
        for (final id in rawBookmarks) {
          if (!_isValidId(id)) return null;
          bookmarks.add(id as String);
        }
      } else if (rawBookmarks != null) {
        return null;
      }

      final lang = decoded['language'] == 'en' ? 'en' : 'ar';
      final theme = switch (decoded['themeMode']) {
        'light' => 'light',
        'system' => 'system',
        _ => 'dark',
      };

      return BackupPayload(
        completed: completed,
        ignored: ignored,
        bookmarks: bookmarks,
        language: lang,
        themeMode: theme,
        skin: decoded['skin'] is String ? decoded['skin'] as String : null,
        themeId:
            decoded['themeId'] is String ? decoded['themeId'] as String : null,
        fontStyle: decoded['fontStyle'] is String ? decoded['fontStyle'] as String : null,
      );
    } catch (_) {
      return null;
    }
  }
}
