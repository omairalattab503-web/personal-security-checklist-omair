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
  String toString() => 'GeminiApiException($errorState, status=$statusCode): $safeMessage';
}

/// HTTPS REST client for the official Google Gemini API (`v1beta`).
///
/// Security practices:
/// - Transmits the API key exclusively via the `x-goog-api-key` HTTP header
///   (never in URL query parameters).
/// - Never logs the API key and strips any accidental echo of the key from
///   server error messages before exposing exceptions.
/// - Discovers models dynamically via `GET /v1beta/models` and filters strictly
///   to models advertising `generateContent`.
class GeminiApiClient {
  GeminiApiClient({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  static const String baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
  static const Duration discoveryTimeout = Duration(seconds: 20);
  static const Duration generationTimeout = Duration(seconds: 30);
  static const int maxModelPages = 5;

  final http.Client _client;
  final bool _ownsClient;

  void dispose() {
    if (_ownsClient) _client.close();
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

  /// Fetches all models available to [apiKey] that support `generateContent`.
  Future<List<GeminiModelInfo>> listConversationalModels(String apiKey) async {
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

      final http.Response response;
      try {
        response = await _client
            .get(
              uri,
              headers: {
                'x-goog-api-key': trimmedKey,
                'Accept': 'application/json',
              },
            )
            .timeout(discoveryTimeout);
      } on TimeoutException {
        throw const GeminiApiException(
          errorState: BasirahConnectionState.networkError,
          safeMessage: 'Connection timed out while fetching models.',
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

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _mapErrorResponse(response, trimmedKey);
      }

      Map<String, dynamic> decoded;
      try {
        final raw = jsonDecode(utf8.decode(response.bodyBytes));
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
        final byName = a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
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
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.emptyKey,
        safeMessage: 'API key is empty.',
      );
    }

    final normalizedModel =
        modelName.startsWith('models/') ? modelName.trim() : 'models/${modelName.trim()}';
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

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'x-goog-api-key': trimmedKey,
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
            },
            body: utf8.encode(body),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: 'Connection timed out while generating response.',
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

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _mapErrorResponse(response, trimmedKey);
    }

    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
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
          final parts = content['parts'];
          if (parts is List) {
            final buffer = StringBuffer();
            for (final part in parts) {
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

  /// Calls `POST /v1beta/{modelName}:generateContent` with structured JSON
  /// output (and optional inline image bytes for multimodal models).
  ///
  /// If a model rejects `responseSchema` with HTTP 400 (`INVALID_ARGUMENT`),
  /// performs one controlled fallback retry without `responseSchema` while
  /// retaining strict JSON instructions.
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

    Future<http.Response> send(bool includeSchema) async {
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

      try {
        return await _client
            .post(
              uri,
              headers: {
                'x-goog-api-key': trimmedKey,
                'Content-Type': 'application/json; charset=utf-8',
                'Accept': 'application/json',
              },
              body: utf8.encode(payload),
            )
            .timeout(timeout);
      } on TimeoutException {
        throw const GeminiApiException(
          errorState: BasirahConnectionState.networkError,
          safeMessage: 'Connection timed out while analyzing submission.',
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
    }

    var response = await send(responseSchema != null);
    if (cancelToken?.isCancelled == true) {
      throw const AnalysisCancelledException();
    }

    // Controlled single fallback if the selected model rejects responseSchema.
    if (responseSchema != null && response.statusCode == 400) {
      final errBody = utf8.decode(response.bodyBytes, allowMalformed: true).toUpperCase();
      if (!errBody.contains('API_KEY_INVALID') &&
          !errBody.contains('API KEY NOT VALID')) {
        response = await send(false);
        if (cancelToken?.isCancelled == true) {
          throw const AnalysisCancelledException();
        }
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _mapErrorResponse(response, trimmedKey);
    }

    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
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

  GeminiApiException _mapErrorResponse(http.Response response, String apiKey) {
    var apiMessage = '';
    var apiStatus = '';
    final detailsReasons = <String>[];

    try {
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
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
      apiMessage.isNotEmpty ? apiMessage : 'HTTP ${response.statusCode}',
      apiKey,
    );
    final upper = '${apiMessage.toUpperCase()} ${apiStatus.toUpperCase()} ${detailsReasons.join(' ')}';

    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        upper.contains('API_KEY_INVALID') ||
        upper.contains('API KEY NOT VALID') ||
        upper.contains('UNAUTHENTICATED')) {
      return GeminiApiException(
        errorState: BasirahConnectionState.invalidApiKey,
        safeMessage: safeMsg,
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 429 || upper.contains('RESOURCE_EXHAUSTED')) {
      final isQuota = upper.contains('QUOTA') || upper.contains('BILLING');
      return GeminiApiException(
        errorState: isQuota
            ? BasirahConnectionState.quotaExceeded
            : BasirahConnectionState.rateLimited,
        safeMessage: safeMsg,
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 404 ||
        upper.contains('NOT_FOUND') ||
        upper.contains('NOT SUPPORTED FOR GENERATECONTENT') ||
        upper.contains('MODEL IS NOT FOUND') ||
        upper.contains('MODEL_NOT_FOUND')) {
      return GeminiApiException(
        errorState: BasirahConnectionState.modelUnavailable,
        safeMessage: safeMsg,
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 500) {
      return GeminiApiException(
        errorState: BasirahConnectionState.networkError,
        safeMessage: safeMsg,
        statusCode: response.statusCode,
      );
    }

    return GeminiApiException(
      errorState: BasirahConnectionState.networkError,
      safeMessage: safeMsg,
      statusCode: response.statusCode,
    );
  }
}
