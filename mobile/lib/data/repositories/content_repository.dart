import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bundle_models.dart';
import '../models/story_models.dart';

/// Loads bundled NEXARYX content with support for silent cached OTA updates.
class ContentRepository {
  static const bundleAsset = 'assets/data/nexaryx_bundle.json';
  static const storiesAsset = 'assets/data/cybersecurity_stories.json';
  static const noticesAsset = 'assets/data/notices.txt';
  static const _kCachedBundle = 'nx_cached_bundle_json_v1';
  static const _kCachedSha = 'nx_cached_bundle_sha_v1';

  Future<NexaryxBundle> loadBundle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_kCachedBundle);
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached) as Map<String, dynamic>;
        final parsed = NexaryxBundle.fromJson(decoded);
        if (parsed.sections.isNotEmpty && parsed.totalItems > 0) {
          return parsed;
        }
      }
    } catch (_) {
      // Fall back safely to the built-in offline asset bundle.
    }
    final raw = await rootBundle.loadString(bundleAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return NexaryxBundle.fromJson(decoded);
  }

  Future<String?> getCachedBundleSha256() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kCachedSha);
  }

  Future<void> saveCachedBundle(String rawJson, String sha256) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(_kCachedBundle, rawJson),
      prefs.setString(_kCachedSha, sha256.toLowerCase()),
    ]);
  }

  Future<List<CyberStory>> loadStories() async {
    try {
      final raw = await rootBundle.loadString(storiesAsset);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return StoriesCatalog.fromJson(decoded).stories;
    } catch (_) {
      return const [];
    }
  }

  Future<String> loadNotices() async {
    return rootBundle.loadString(noticesAsset);
  }
}
