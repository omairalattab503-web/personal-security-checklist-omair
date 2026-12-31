import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/bundle_models.dart';

/// Loads offline bundled NEXARYX content (structured so optional remote sync
/// can be layered on top in the future).
class ContentRepository {
  static const bundleAsset = 'assets/data/nexaryx_bundle.json';
  static const noticesAsset = 'assets/data/notices.txt';

  Future<NexaryxBundle> loadBundle() async {
    final raw = await rootBundle.loadString(bundleAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return NexaryxBundle.fromJson(decoded);
  }

  Future<String> loadNotices() async {
    return rootBundle.loadString(noticesAsset);
  }
}
