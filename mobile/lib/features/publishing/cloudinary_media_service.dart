import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../core/firebase/firebase_bootstrap.dart';

/// Strict URL allowlist & responsive breakpoint selector for CYBERELLE's
/// Cloudinary account (`un4xuu8y`).
class CloudinaryUrlPolicy {
  const CloudinaryUrlPolicy._();

  static const String cloudName = 'un4xuu8y';
  static const String host = 'res.cloudinary.com';
  static const String allowedPrefix = 'https://res.cloudinary.com/un4xuu8y/';
  static const int maxUrlLength = 2048;
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  /// Validates that [rawUrl] is an HTTPS delivery URL strictly belonging to
  /// CYBERELLE's Cloudinary cloud (`res.cloudinary.com/un4xuu8y/`), with no
  /// userinfo, control chars, or path traversal sequences.
  static bool isValidDeliveryUrl(String? rawUrl) {
    if (rawUrl == null) return false;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || trimmed.length > maxUrlLength) return false;
    if (_controlChars.hasMatch(trimmed)) return false;
    if (!trimmed.startsWith(allowedPrefix)) return false;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    if (uri.scheme.toLowerCase() != 'https') return false;
    if (uri.host.toLowerCase() != host) return false;
    if (uri.userInfo.isNotEmpty) return false;
    if (uri.pathSegments.isEmpty || uri.pathSegments.first != cloudName) {
      return false;
    }
    if (uri.pathSegments.any((seg) => seg == '..' || seg == '.')) return false;
    return true;
  }

  /// Returns `true` when [rawUrl] references Cloudinary `authenticated` private
  /// delivery or carries a signature segment (`s--...--`). Such URLs must
  /// **never** be persisted to disk or logged.
  static bool isAuthenticatedPrivateUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return false;
    return rawUrl.contains('/authenticated/') ||
        RegExp(r'/s--[A-Za-z0-9_-]+--/').hasMatch(rawUrl);
  }

  /// Selects the smallest sufficient verified Cloudinary cover breakpoint for
  /// a widget rendered at [logicalWidth] and [devicePixelRatio].
  static String selectCoverUrl({
    required double logicalWidth,
    required double devicePixelRatio,
    required String thumb400,
    required String card800,
    required String hero1200,
  }) {
    final targetPx = logicalWidth * devicePixelRatio.clamp(1.0, 3.0);
    if (targetPx <= 460 && isValidDeliveryUrl(thumb400)) return thumb400;
    if (targetPx <= 900 && isValidDeliveryUrl(card800)) return card800;
    if (isValidDeliveryUrl(hero1200)) return hero1200;
    if (isValidDeliveryUrl(card800)) return card800;
    return isValidDeliveryUrl(thumb400) ? thumb400 : '';
  }

  /// Selects thumbnail or full verified gallery URL.
  static String selectGalleryUrl({
    required bool fullScreen,
    required String thumb400,
    required String full1200,
  }) {
    if (fullScreen && isValidDeliveryUrl(full1200)) return full1200;
    if (isValidDeliveryUrl(thumb400)) return thumb400;
    return isValidDeliveryUrl(full1200) ? full1200 : '';
  }

  /// Sanitizes an optional URL string, returning `null` if invalid.
  static String? sanitizeOrNull(String? rawUrl) {
    return isValidDeliveryUrl(rawUrl) ? rawUrl!.trim() : null;
  }
}

/// Supported variants accepted by the M3/M6 `getPrivateMediaUrl` callable.
enum PrivateMediaVariant {
  thumb400('thumb400'),
  card800('card800'),
  hero1200('hero1200'),
  videoStream('videoStream'),
  videoPoster('videoPoster');

  const PrivateMediaVariant(this.wireValue);
  final String wireValue;
}

enum PrivateMediaError {
  unauthenticated,
  permissionDenied,
  notFound,
  invalidResponse,
  networkError,
  unconfigured,
}

class PrivateMediaResolution {
  const PrivateMediaResolution.success({
    required this.mediaId,
    required this.url,
    required this.expiresAt,
  }) : error = null;

  const PrivateMediaResolution.failure({
    required this.mediaId,
    required this.error,
  })  : url = null,
        expiresAt = null;

  final String mediaId;
  final String? url;
  final DateTime? expiresAt;
  final PrivateMediaError? error;

  bool get ok => url != null && error == null;
}

/// Abstraction over M3/M6 backend callable `getPrivateMediaUrl`.
///
/// Security contract:
/// - **NEVER** embeds Cloudinary API secrets in Flutter.
/// - **NEVER** persists signed URLs to `SharedPreferences` or logs them.
/// - In-memory cache is strictly TTL-bounded and wiped on logout.
abstract class PrivateMediaGateway {
  bool get isConfigured;

  Future<PrivateMediaResolution> resolvePrivateUrl({
    required String mediaId,
    PrivateMediaVariant variant = PrivateMediaVariant.card800,
    bool forceRefresh = false,
  });

  void clearMemoryCache();
}

class _CachedPrivateUrl {
  const _CachedPrivateUrl({required this.url, required this.expiresAt});
  final String url;
  final DateTime expiresAt;
}

/// Production gateway invoking the existing M3/M6 `getPrivateMediaUrl` Cloud
/// Function via the Firebase Callable HTTPS wire protocol (reusing `http` with
/// `followRedirects = false`, timeout, and bounded response size).
class CloudFunctionsPrivateMediaGateway implements PrivateMediaGateway {
  CloudFunctionsPrivateMediaGateway({
    http.Client? client,
    this.region = 'me-central1',
    this.projectId = 'cyberelle-security',
    this.useEmulator = kUseFirebaseEmulator,
    this.emulatorHost = kFirebaseEmulatorHost,
    this.cacheTtl = const Duration(minutes: 10),
    this.maxCacheEntries = 40,
    this.timeout = const Duration(seconds: 12),
    this.maxResponseBytes = 64 * 1024,
    Future<String?> Function()? idTokenProvider,
    Future<String?> Function()? appCheckTokenProvider,
    DateTime Function()? clock,
  })  : _client = client,
        _idTokenProvider = idTokenProvider,
        _appCheckTokenProvider = appCheckTokenProvider,
        _clock = clock ?? _utcNow;

  static DateTime _utcNow() => DateTime.now().toUtc();

  final http.Client? _client;
  final String region;
  final String projectId;
  final bool useEmulator;
  final String emulatorHost;
  final Duration cacheTtl;
  final int maxCacheEntries;
  final Duration timeout;
  final int maxResponseBytes;
  final Future<String?> Function()? _idTokenProvider;
  final Future<String?> Function()? _appCheckTokenProvider;
  final DateTime Function() _clock;

  /// Strictly in-memory cache — never persisted to disk or logged.
  final Map<String, _CachedPrivateUrl> _memoryCache = {};

  @override
  bool get isConfigured => true;

  Uri _endpointUri() {
    if (useEmulator) {
      return Uri.parse(
        'http://$emulatorHost:5001/$projectId/$region/getPrivateMediaUrl',
      );
    }
    return Uri.parse(
      'https://$region-$projectId.cloudfunctions.net/getPrivateMediaUrl',
    );
  }

  Future<String?> _getIdToken() async {
    if (_idTokenProvider != null) return _idTokenProvider();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<String?> _getAppCheckToken() async {
    if (_appCheckTokenProvider != null) return _appCheckTokenProvider();
    try {
      return await FirebaseAppCheck.instance.getToken(false);
    } catch (_) {
      return null;
    }
  }

  void _evictExpired(DateTime now) {
    _memoryCache.removeWhere((_, entry) => !entry.expiresAt.isAfter(now));
    while (_memoryCache.length >= maxCacheEntries) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
  }

  @override
  Future<PrivateMediaResolution> resolvePrivateUrl({
    required String mediaId,
    PrivateMediaVariant variant = PrivateMediaVariant.card800,
    bool forceRefresh = false,
  }) async {
    final trimmedId = mediaId.trim();
    if (trimmedId.isEmpty || trimmedId.length > 128) {
      return PrivateMediaResolution.failure(
        mediaId: trimmedId,
        error: PrivateMediaError.invalidResponse,
      );
    }

    final cacheKey = '$trimmedId|${variant.wireValue}';
    final now = _clock();
    if (!forceRefresh) {
      final cached = _memoryCache[cacheKey];
      if (cached != null && cached.expiresAt.isAfter(now)) {
        return PrivateMediaResolution.success(
          mediaId: trimmedId,
          url: cached.url,
          expiresAt: cached.expiresAt,
        );
      }
      _memoryCache.remove(cacheKey);
    }

    final idToken = await _getIdToken();
    if (idToken == null || idToken.isEmpty) {
      return PrivateMediaResolution.failure(
        mediaId: trimmedId,
        error: PrivateMediaError.unauthenticated,
      );
    }

    final appCheckToken = await _getAppCheckToken();
    final endpoint = _endpointUri();
    final payload = jsonEncode({
      'data': {
        'mediaId': trimmedId,
        'variant': variant.wireValue,
      },
    });

    final client = _client ?? http.Client();
    final ownsClient = _client == null;
    try {
      final req = http.Request('POST', endpoint)
        ..followRedirects = false
        ..headers['Content-Type'] = 'application/json'
        ..headers['Accept'] = 'application/json'
        ..headers['Authorization'] = 'Bearer $idToken'
        ..body = payload;
      if (appCheckToken != null && appCheckToken.isNotEmpty) {
        req.headers['X-Firebase-AppCheck'] = appCheckToken;
      }

      final streamed = await client.send(req).timeout(timeout);
      if (streamed.statusCode >= 300 && streamed.statusCode < 400) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.invalidResponse,
        );
      }

      final bytes = <int>[];
      await for (final chunk in streamed.stream.timeout(timeout)) {
        if (bytes.length + chunk.length > maxResponseBytes) {
          return PrivateMediaResolution.failure(
            mediaId: trimmedId,
            error: PrivateMediaError.invalidResponse,
          );
        }
        bytes.addAll(chunk);
      }

      if (streamed.statusCode == 401) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.unauthenticated,
        );
      }
      if (streamed.statusCode == 403) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.permissionDenied,
        );
      }
      if (streamed.statusCode == 404) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.notFound,
        );
      }
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.networkError,
        );
      }

      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.invalidResponse,
        );
      }
      final result = decoded['result'];
      if (result is! Map<String, dynamic>) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.invalidResponse,
        );
      }
      final signedUrl = result['url']?.toString() ?? '';
      if (!CloudinaryUrlPolicy.isValidDeliveryUrl(signedUrl)) {
        return PrivateMediaResolution.failure(
          mediaId: trimmedId,
          error: PrivateMediaError.invalidResponse,
        );
      }

      final expiresAt = now.add(cacheTtl);
      _evictExpired(now);
      _memoryCache[cacheKey] = _CachedPrivateUrl(
        url: signedUrl,
        expiresAt: expiresAt,
      );
      return PrivateMediaResolution.success(
        mediaId: trimmedId,
        url: signedUrl,
        expiresAt: expiresAt,
      );
    } on TimeoutException {
      return PrivateMediaResolution.failure(
        mediaId: trimmedId,
        error: PrivateMediaError.networkError,
      );
    } on SocketException {
      return PrivateMediaResolution.failure(
        mediaId: trimmedId,
        error: PrivateMediaError.networkError,
      );
    } catch (_) {
      return PrivateMediaResolution.failure(
        mediaId: trimmedId,
        error: PrivateMediaError.networkError,
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  @override
  void clearMemoryCache() {
    _memoryCache.clear();
  }
}

/// Safe fallback when Firebase is unconfigured or offline tests run without media auth.
class NoopPrivateMediaGateway implements PrivateMediaGateway {
  const NoopPrivateMediaGateway();

  @override
  bool get isConfigured => false;

  @override
  Future<PrivateMediaResolution> resolvePrivateUrl({
    required String mediaId,
    PrivateMediaVariant variant = PrivateMediaVariant.card800,
    bool forceRefresh = false,
  }) async {
    return PrivateMediaResolution.failure(
      mediaId: mediaId,
      error: PrivateMediaError.unconfigured,
    );
  }

  @override
  void clearMemoryCache() {}
}

/// Deterministic in-memory [PrivateMediaGateway] strictly for automated tests.
class InMemoryPrivateMediaGateway implements PrivateMediaGateway {
  InMemoryPrivateMediaGateway({
    this.authenticated = true,
    this.permissionDenied = false,
    this.cacheTtl = const Duration(minutes: 10),
    DateTime Function()? clock,
  }) : _clock = clock ?? _utcNow;

  static DateTime _utcNow() => DateTime.now().toUtc();

  bool authenticated;
  bool permissionDenied;
  final Duration cacheTtl;
  final DateTime Function() _clock;
  int fetchCount = 0;
  int clearCount = 0;

  final Map<String, String> _assets = {};
  final Map<String, _CachedPrivateUrl> _cache = {};

  void seed(String mediaId, String signedCloudinaryUrl) {
    _assets[mediaId] = signedCloudinaryUrl;
  }

  @override
  bool get isConfigured => true;

  @override
  Future<PrivateMediaResolution> resolvePrivateUrl({
    required String mediaId,
    PrivateMediaVariant variant = PrivateMediaVariant.card800,
    bool forceRefresh = false,
  }) async {
    final now = _clock();
    final key = '$mediaId|${variant.wireValue}';
    if (!authenticated) {
      return PrivateMediaResolution.failure(
        mediaId: mediaId,
        error: PrivateMediaError.unauthenticated,
      );
    }
    if (permissionDenied) {
      return PrivateMediaResolution.failure(
        mediaId: mediaId,
        error: PrivateMediaError.permissionDenied,
      );
    }
    if (!forceRefresh) {
      final hit = _cache[key];
      if (hit != null && hit.expiresAt.isAfter(now)) {
        return PrivateMediaResolution.success(
          mediaId: mediaId,
          url: hit.url,
          expiresAt: hit.expiresAt,
        );
      }
    }
    fetchCount++;
    final url = _assets[mediaId];
    if (url == null || !CloudinaryUrlPolicy.isValidDeliveryUrl(url)) {
      return PrivateMediaResolution.failure(
        mediaId: mediaId,
        error: url == null
            ? PrivateMediaError.notFound
            : PrivateMediaError.invalidResponse,
      );
    }
    final expiresAt = now.add(cacheTtl);
    _cache[key] = _CachedPrivateUrl(url: url, expiresAt: expiresAt);
    return PrivateMediaResolution.success(
      mediaId: mediaId,
      url: url,
      expiresAt: expiresAt,
    );
  }

  @override
  void clearMemoryCache() {
    clearCount++;
    _cache.clear();
  }
}
