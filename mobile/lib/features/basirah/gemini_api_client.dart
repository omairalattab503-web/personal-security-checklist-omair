import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'basirah_models.dart';

class AnalysisCancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() {
    _cancelled = true;
  }
}

class AnalysisCancelledException implements Exception {
  const AnalysisCancelledException();
}

class GeminiApiException implements Exception {
  const GeminiApiException({
    required this.errorState,
    required this.safeMessage,
    this.statusCode,
  });

  final BasirahConnectionState errorState;
  final String safeMessage;
  final int? statusCode;

  @override
  String toString() =>
      'GeminiApiException($errorState, status=$statusCode): $safeMessage';
}

/// Hardened HTTPS REST client for the official Google Gemini API (`v1beta`).
///
/// Security guarantees (Phase 00.1 — F-09):
/// - Enforces HTTPS and exact allowed host (`generativelanguage.googleapis.com`)
///   with no userInfo and no non-default port.
/// - Disables automatic redirects (`followRedirects = false`) and rejects ALL
///   `3xx` responses so the `x-goog-api-key` custom header can NEVER be
///   forwarded to an unexpected host.
/// - Streams every response with a strict `maxResponseBytes` (`2 MB`) cap and
///   clean stream cancellation on oversize or cooperative cancellation.
/// - Transmits the API key exclusively via the `x-goog-api-key` HTTP header
///   (never in URL query parameters or logs) and scrubs echoes from errors.
class GeminiApiClient {
  GeminiApiClient({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
  static const String allowedHost = 'generativelanguage.googleapis.com';
  static const int maxResponseBytes = 2 * 1024 * 1024; // 2 MB
  static const Duration discoveryTimeout = Duration(seconds: 20);
  static const Duration generationTimeout = Duration(seconds: 30);
  static const int maxModelPages = 5;

  final http.Client _client;
  final bool _ownsClient;

  void dispose() {
    if (_ownsClient) _client.close();
  }

  /// Validates that [uri] strictly targets the official HTTPS Gemini endpoint.
  static bool isTrustedGeminiUri(Uri uri) {
    return uri.scheme.toLowerCase() == 'https' &&
        uri.hasAuthority &&
        uri.host.toLowerCase() == allowedHost &&
        uri.userInfo.isEmpty &&
        !uri.hasPort;
  }

  /// Strips any occurrence of [apiKey] from [raw] so secrets never leak in UI
  /// errors or exception strings.
  static String sanitizeErrorMessage(String raw, String apiKey) {
    var safe = raw.trim();
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isNotEmpty) {
      safe = safe.replaceAll(trimmedKey, '[REDACTED]');
    }
    if (safe.length > 260) {
      safe = '${safe.substring(0, 260)}…';
    }
    return safe;
  }

  Future<(int, Uint8List)> _sendHardenedRequest({
    required String method,
    required Uri uri,
    required String apiKey,
    Map<String, String> headers = const {},
    List<int>? bodyBytes,
    required Duration timeout,
    AnalysisCancelToken? cancelToken,
  }) async {
    if (!isTrustedGeminiUri(uri)) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Blocked untrusted Gemini endpoint URL.',
      );
    }
    if (cancelToken?.isCancelled == true) {
      throw const AnalysisCancelledException();
    }

    final request = http.Request(method, uri)
      ..followRedirects = false
      ..maxRedirects = 0
      ..headers.addAll({
        'x-goog-api-key': apiKey,
        'Accept': 'application/json',
        ...headers,
      });
    if (bodyBytes != null) {
      request.bodyBytes = bodyBytes;
    }

    final http.StreamedResponse streamed;
    try {
      streamed = await _client.send(request).timeout(timeout);
    } on TimeoutException {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Connection timed out while contacting Gemini API.',
      );
    } on SocketException {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'No internet connection or unable to reach Gemini API.',
      );
    } on http.ClientException {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'HTTP client error while contacting Gemini API.',
      );
    }

    final statusCode = streamed.statusCode;

    // Never follow redirects on requests carrying x-goog-api-key.
    if (statusCode >= 300 && statusCode < 400) {
      await _cancelStreamSafely(streamed.stream);
      throw GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Unexpected redirect from Gemini API was blocked.',
        statusCode: statusCode,
      );
    }

    final declaredLength = streamed.contentLength;
    if (declaredLength != null && declaredLength > maxResponseBytes) {
      await _cancelStreamSafely(streamed.stream);
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Gemini API response exceeded allowed size limit.',
      );
    }

    final builder = BytesBuilder(copy: false);
    final completer = Completer<Uint8List>();
    StreamSubscription<List<int>>? sub;
    var aborted = false;

    sub = streamed.stream.listen(
      (chunk) {
        if (aborted) return;
        if (cancelToken?.isCancelled == true) {
          aborted = true;
          sub?.cancel();
          if (!completer.isCompleted) {
            completer.completeError(const AnalysisCancelledException());
          }
          return;
        }
        if (builder.length + chunk.length > maxResponseBytes) {
          aborted = true;
          sub?.cancel();
          if (!completer.isCompleted) {
            completer.completeError(
              const GeminiApiException(
                errorState: BasirahConnectionState.networkError,
                safeMessage:
                    'Gemini API response exceeded allowed size limit.',
              ),
            );
          }
          return;
        }
        builder.add(chunk);
      },
      onError: (Object error) {
        if (completer.isCompleted) return;
        if (error is TimeoutException) {
          completer.completeError(
            const GeminiApiException(
              errorState: BasirahConnectionState.networkError,
              safeMessage: 'Connection timed out while reading response.',
            ),
          );
        } else if (error is SocketException || error is http.ClientException) {
          completer.completeError(
            const GeminiApiException(
              errorState: BasirahConnectionState.networkError,
              safeMessage: 'Network error while reading Gemini API response.',
            ),
          );
        } else {
          completer.completeError(error);
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.complete(builder.toBytes());
        }
      },
      cancelOnError: true,
    );

    final Uint8List bytes;
    try {
      bytes = await completer.future.timeout(timeout);
    } on TimeoutException {
      aborted = true;
      await sub.cancel();
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Connection timed out while reading response.',
      );
    }
    return (statusCode, bytes);
  }

  Future<void> _cancelStreamSafely(http.ByteStream stream) async {
    try {
      final sub = stream.listen((_) {});
      await sub.cancel();
    } catch (_) {
      // Ignore cancellation errors.
    }
  }

  /// Fetches all models available to [apiKey] that support `generateContent`.
  Future<List<GeminiModelInfo>> listConversationalModels(
    String apiKey, {
    AnalysisCancelToken? cancelToken,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.emptyKey,
        safeMessage: 'API key is empty.',
      );
    }

    final discovered = <String, GeminiModelInfo>{};
    String? pageToken;

    for (var page = 0; page < maxModelPages; page++) {
      final query = <String, String>{
        'pageSize': '200',
        if (pageToken != null && pageToken.isNotEmpty) 'pageToken': pageToken,
      };
      final uri = Uri.parse('$baseUrl/models').replace(queryParameters: query);

      final (statusCode, bodyBytes) = await _sendHardenedRequest(
        method: 'GET',
        uri: uri,
        apiKey: trimmedKey,
        timeout: discoveryTimeout,
        cancelToken: cancelToken,
      );

      if (statusCode < 200 || statusCode >= 300) {
        throw _mapErrorResponse(statusCode, bodyBytes, trimmedKey);
      }

      Map<String, dynamic> decoded;
      try {
        final raw = jsonDecode(utf8.decode(bodyBytes));
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('Unexpected response payload.');
        }
        decoded = raw;
      } catch (_) {
        throw const GeminiApiException(
          errorState: BasirahConnectionState.networkError,
          safeMessage: 'Received an unexpected response from Gemini API.',
        );
      }

      final rawModels = decoded['models'];
      if (rawModels is List) {
        for (final entry in rawModels) {
          if (entry is! Map<String, dynamic>) continue;
          final model = GeminiModelInfo.fromJson(entry);
          if (model.hasValidName && model.supportsGenerateContent) {
            discovered[model.name] = model;
          }
        }
      }

      final nextToken = decoded['nextPageToken'];
      if (nextToken is String && nextToken.trim().isNotEmpty) {
        pageToken = nextToken.trim();
      } else {
        break;
      }
    }

    final list = discovered.values.toList()
      ..sort((a, b) {
        final byName =
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
        if (byName != 0) return byName;
        return a.name.compareTo(b.name);
      });
    return list;
  }

  /// Calls `POST /v1beta/{modelName}:generateContent` with `systemInstruction`
  /// and multi-turn conversation history.
  Future<String> generateContent({
    required String apiKey,
    required String modelName,
    required String systemInstruction,
    required List<BasirahMessage> history,
    int maxOutputTokens = 2048,
    Duration timeout = generationTimeout,
    AnalysisCancelToken? cancelToken,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.emptyKey,
        safeMessage: 'API key is empty.',
      );
    }

    final normalizedModel = modelName.startsWith('models/')
        ? modelName.trim()
        : 'models/${modelName.trim()}';
    if (!GeminiModelInfo.validModelNamePattern.hasMatch(normalizedModel)) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.modelUnavailable,
        safeMessage: 'Invalid model identifier.',
      );
    }

    final contents = <Map<String, dynamic>>[
      for (final msg in history)
        if (!msg.isError && msg.text.trim().isNotEmpty)
          {
            'role': msg.role == BasirahRole.model ? 'model' : 'user',
            'parts': [
              {'text': msg.text},
            ],
          },
    ];
    if (contents.isEmpty) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.blockedResponse,
        safeMessage: 'No message content to send.',
      );
    }

    final uri = Uri.parse('$baseUrl/$normalizedModel:generateContent');
    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'maxOutputTokens': maxOutputTokens,
      },
    });

    final (statusCode, bodyBytes) = await _sendHardenedRequest(
      method: 'POST',
      uri: uri,
      apiKey: trimmedKey,
      headers: const {'Content-Type': 'application/json; charset=utf-8'},
      bodyBytes: utf8.encode(body),
      timeout: timeout,
      cancelToken: cancelToken,
    );

    if (statusCode < 200 || statusCode >= 300) {
      throw _mapErrorResponse(statusCode, bodyBytes, trimmedKey);
    }

    return _extractCandidateText(bodyBytes);
  }

  /// Calls `POST /v1beta/{modelName}:generateContent` with structured JSON
  /// output (and optional inline image bytes for multimodal models).
  Future<String> generateStructuredAnalysis({
    required String apiKey,
    required String modelName,
    required String systemInstruction,
    required String userPrompt,
    Uint8List? inlineImageBytes,
    String? inlineImageMimeType,
    Map<String, dynamic>? responseSchema,
    int maxOutputTokens = 2048,
    Duration timeout = const Duration(seconds: 35),
    AnalysisCancelToken? cancelToken,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.emptyKey,
        safeMessage: 'API key is empty.',
      );
    }

    final normalizedModel = modelName.startsWith('models/')
        ? modelName.trim()
        : 'models/${modelName.trim()}';
    if (!GeminiModelInfo.validModelNamePattern.hasMatch(normalizedModel)) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.modelUnavailable,
        safeMessage: 'Invalid model identifier.',
      );
    }

    if (cancelToken?.isCancelled == true) {
      throw const AnalysisCancelledException();
    }

    final parts = <Map<String, dynamic>>[
      {'text': userPrompt},
      if (inlineImageBytes != null && inlineImageBytes.isNotEmpty)
        {
          'inlineData': {
            'mimeType': inlineImageMimeType ?? 'image/jpeg',
            'data': base64Encode(inlineImageBytes),
          },
        },
    ];

    Future<(int, Uint8List)> send(bool includeSchema) async {
      final uri = Uri.parse('$baseUrl/$normalizedModel:generateContent');
      final genConfig = <String, dynamic>{
        'maxOutputTokens': maxOutputTokens,
        if (includeSchema) 'responseMimeType': 'application/json',
        if (includeSchema && responseSchema != null)
          'responseSchema': responseSchema,
      };
      final payload = jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemInstruction},
          ],
        },
        'contents': [
          {'role': 'user', 'parts': parts},
        ],
        'generationConfig': genConfig,
      });

      return _sendHardenedRequest(
        method: 'POST',
        uri: uri,
        apiKey: trimmedKey,
        headers: const {'Content-Type': 'application/json; charset=utf-8'},
        bodyBytes: utf8.encode(payload),
        timeout: timeout,
        cancelToken: cancelToken,
      );
    }

    var (statusCode, bodyBytes) = await send(responseSchema != null);
    if (cancelToken?.isCancelled == true) {
      throw const AnalysisCancelledException();
    }

    // Controlled single fallback if the selected model rejects responseSchema.
    if (responseSchema != null && statusCode == 400) {
      final errBody =
          utf8.decode(bodyBytes, allowMalformed: true).toUpperCase();
      if (!errBody.contains('API_KEY_INVALID') &&
          !errBody.contains('API KEY NOT VALID')) {
        (statusCode, bodyBytes) = await send(false);
        if (cancelToken?.isCancelled == true) {
          throw const AnalysisCancelledException();
        }
      }
    }

    if (statusCode < 200 || statusCode >= 300) {
      throw _mapErrorResponse(statusCode, bodyBytes, trimmedKey);
    }

    return _extractCandidateText(bodyBytes);
  }

  String _extractCandidateText(Uint8List bodyBytes) {
    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(utf8.decode(bodyBytes));
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Unexpected response payload.');
      }
      decoded = raw;
    } catch (_) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Received an unexpected response from Gemini API.',
      );
    }

    final candidates = decoded['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final first = candidates.first;
      if (first is Map<String, dynamic>) {
        final content = first['content'];
        if (content is Map<String, dynamic>) {
          final respParts = content['parts'];
          if (respParts is List) {
            final buffer = StringBuffer();
            for (final part in respParts) {
              if (part is Map<String, dynamic> && part['text'] is String) {
                buffer.write(part['text'] as String);
              }
            }
            final text = buffer.toString().trim();
            if (text.isNotEmpty) return text;
          }
        }
      }
    }

    throw const GeminiApiException(
      errorState: BasirahConnectionState.blockedResponse,
      safeMessage: 'No text candidate returned by the model.',
    );
  }

  GeminiApiException _mapErrorResponse(
    int statusCode,
    Uint8List bodyBytes,
    String apiKey,
  ) {
    var apiMessage = '';
    var apiStatus = '';
    final detailsReasons = <String>[];

    try {
      final raw = jsonDecode(utf8.decode(bodyBytes));
      if (raw is Map<String, dynamic>) {
        final err = raw['error'];
        if (err is Map<String, dynamic>) {
          apiMessage = (err['message'] ?? '').toString();
          apiStatus = (err['status'] ?? '').toString();
          final details = err['details'];
          if (details is List) {
            for (final d in details) {
              if (d is Map<String, dynamic> && d['reason'] is String) {
                detailsReasons.add((d['reason'] as String).toUpperCase());
              }
            }
          }
        }
      }
    } catch (_) {
      apiMessage = '';
    }

    final safeMsg = sanitizeErrorMessage(
      apiMessage.isNotEmpty ? apiMessage : 'HTTP $statusCode',
      apiKey,
    );
    final upper =
        '${apiMessage.toUpperCase()} ${apiStatus.toUpperCase()} ${detailsReasons.join(' ')}';

    if (statusCode == 401 ||
        statusCode == 403 ||
        upper.contains('API_KEY_INVALID') ||
        upper.contains('API KEY NOT VALID') ||
        upper.contains('UNAUTHENTICATED')) {
      return GeminiApiException(
        errorState: BasirahConnectionState.invalidApiKey,
        safeMessage: safeMsg,
        statusCode: statusCode,
      );
    }

    if (statusCode == 429 || upper.contains('RESOURCE_EXHAUSTED')) {
      final isQuota = upper.contains('QUOTA') || upper.contains('BILLING');
      return GeminiApiException(
        errorState: isQuota
            ? BasirahConnectionState.quotaExceeded
            : BasirahConnectionState.rateLimited,
        safeMessage: safeMsg,
        statusCode: statusCode,
      );
    }

    if (statusCode == 404 ||
        upper.contains('NOT_FOUND') ||
        upper.contains('NOT SUPPORTED FOR GENERATECONTENT') ||
        upper.contains('MODEL IS NOT FOUND') ||
        upper.contains('MODEL_NOT_FOUND')) {
      return GeminiApiException(
        errorState: BasirahConnectionState.modelUnavailable,
        safeMessage: safeMsg,
        statusCode: statusCode,
      );
    }

    return GeminiApiException(
      errorState: BasirahConnectionState.networkError,
      safeMessage: safeMsg,
      statusCode: statusCode,
    );
  }
}
