import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'threat_source_registry.dart';

enum RemoteFetchOutcome {
  ok,
  notModified,
  offlineOrNetworkError,
  httpError,
  oversized,
  untrustedOrRedirectBlocked,
  timeout,
}

class RemoteManifestResponse {
  const RemoteManifestResponse({
    required this.outcome,
    this.body,
    this.etag,
    this.lastModified,
    this.statusCode,
  });

  final RemoteFetchOutcome outcome;
  final String? body;
  final String? etag;
  final String? lastModified;
  final int? statusCode;
}

/// Hardened HTTPS-only remote manifest client for Phase 5.
///
/// Security guarantees:
/// - Strict host allowlist checked on initial URI AND every manual redirect hop.
/// - `followRedirects = false` (max 3 hops).
/// - Bounded response size (`maxBytes = 512 KB`).
/// - Conditional requests via `ETag` (`If-None-Match`) & `Last-Modified`.
/// - Zero personal user data transmitted.
class ThreatContentService {
  ThreatContentService({http.Client? client, String? manifestUrl})
      : _client = client ?? http.Client(),
        manifestUrl = manifestUrl ?? defaultManifestUrl;

  static const String defaultManifestUrl =
      'https://raw.githubusercontent.com/omairalattab503-web/personal-security-checklist-omair/master/mobile/assets/data/threat_intel_manifest.json';

  static const int maxBytes = 512 * 1024;
  static const int maxRedirects = 3;
  static const Duration requestTimeout = Duration(seconds: 12);

  final http.Client _client;
  final String manifestUrl;

  Future<RemoteManifestResponse> fetchManifest({
    String? etag,
    String? lastModified,
    int maxAttempts = 2,
  }) async {
    final initialUri = Uri.tryParse(manifestUrl);
    if (initialUri == null || !ThreatSourceRegistry.isTrustedManifestUri(initialUri)) {
      return const RemoteManifestResponse(
        outcome: RemoteFetchOutcome.untrustedOrRedirectBlocked,
      );
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      if (etag != null && etag.trim().isNotEmpty) 'If-None-Match': etag.trim(),
      if (lastModified != null && lastModified.trim().isNotEmpty)
        'If-Modified-Since': lastModified.trim(),
    };

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final streamed = await _sendWithSafeRedirects(initialUri, headers);
        final code = streamed.statusCode;

        if (code == 304) {
          await streamed.stream.drain<void>();
          return RemoteManifestResponse(
            outcome: RemoteFetchOutcome.notModified,
            statusCode: 304,
            etag: streamed.headers['etag'] ?? etag,
            lastModified: streamed.headers['last-modified'] ?? lastModified,
          );
        }

        if (code >= 500 && attempt < maxAttempts) {
          await streamed.stream.drain<void>();
          continue;
        }

        if (code != 200) {
          await streamed.stream.drain<void>();
          return RemoteManifestResponse(
            outcome: RemoteFetchOutcome.httpError,
            statusCode: code,
          );
        }

        final bytes = await _readBounded(streamed, maxBytes);
        if (bytes == null) {
          return const RemoteManifestResponse(
            outcome: RemoteFetchOutcome.oversized,
            statusCode: 200,
          );
        }

        return RemoteManifestResponse(
          outcome: RemoteFetchOutcome.ok,
          statusCode: 200,
          body: utf8.decode(bytes),
          etag: streamed.headers['etag'],
          lastModified: streamed.headers['last-modified'],
        );
      } on FormatException {
        return const RemoteManifestResponse(
          outcome: RemoteFetchOutcome.untrustedOrRedirectBlocked,
        );
      } on TimeoutException {
        if (attempt < maxAttempts) continue;
        return const RemoteManifestResponse(outcome: RemoteFetchOutcome.timeout);
      } on SocketException {
        return const RemoteManifestResponse(
          outcome: RemoteFetchOutcome.offlineOrNetworkError,
        );
      } on http.ClientException {
        return const RemoteManifestResponse(
          outcome: RemoteFetchOutcome.offlineOrNetworkError,
        );
      }
    }

    return const RemoteManifestResponse(outcome: RemoteFetchOutcome.httpError);
  }

  Future<http.StreamedResponse> _sendWithSafeRedirects(
    Uri initialUri,
    Map<String, String> headers,
  ) async {
    var current = initialUri;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      if (!ThreatSourceRegistry.isTrustedManifestUri(current)) {
        throw const FormatException('Untrusted manifest host or insecure scheme');
      }
      final req = http.Request('GET', current)
        ..followRedirects = false
        ..headers.addAll(headers);
      final resp = await _client.send(req).timeout(requestTimeout);
      final code = resp.statusCode;
      if (code == 301 || code == 302 || code == 303 || code == 307 || code == 308) {
        final location = resp.headers['location'];
        await resp.stream.drain<void>();
        if (location == null || location.trim().isEmpty || hop == maxRedirects) {
          throw const FormatException('Invalid or excessive redirect');
        }
        current = current.resolve(location.trim());
        continue;
      }
      return resp;
    }
    throw const FormatException('Excessive redirects');
  }

  Future<List<int>?> _readBounded(http.StreamedResponse response, int limit) async {
    if (response.contentLength != null && response.contentLength! > limit) {
      return null;
    }
    final buf = <int>[];
    await for (final chunk in response.stream.timeout(requestTimeout)) {
      if (buf.length + chunk.length > limit) return null;
      buf.addAll(chunk);
    }
    return buf;
  }

  void dispose() => _client.close();
}
