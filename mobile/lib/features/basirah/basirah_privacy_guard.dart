import 'dart:typed_data';

class RedactionResult {
  const RedactionResult({
    required this.sanitizedText,
    required this.redactionsCount,
    required this.redactedKinds,
  });

  final String sanitizedText;
  final int redactionsCount;
  final List<String> redactedKinds;
}

/// Privacy-first preprocessing, OWASP prompt-injection detection, EXIF removal,
/// and untrusted HTML sanitization for Phase 4 BASIRAH AI.
class BasirahPrivacyGuard {
  const BasirahPrivacyGuard._();

  static const int maxMessageChars = 4000;
  static const int maxUrlChars = 2048;
  static const int maxSituationChars = 3000;
  static const int maxImageBytes = 2 * 1024 * 1024; // 2 MB

  static final RegExp _apiKeyPattern = RegExp(r'AIza[0-9A-Za-z\-_]{20,}');
  static final RegExp _bearerTokenPattern =
      RegExp(r'\bBearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false);
  static final RegExp _cardPattern =
      RegExp(r'\b(?:\d[ -]?){13,18}\d\b');
  static final RegExp _labeledSecretPattern = RegExp(
    r'(password|passwd|pwd|pin|secret|كلمة\s*المرور|الرقم\s*السري|رمز\s*التحقق|otp|code)\s*[:=\-]\s*\S+',
    caseSensitive: false,
  );
  static final RegExp _otpLinePattern = RegExp(
    r'(?:otp|verification\s+code|رمز\s*التحقق|كود\s*التفعيل)[^0-9\n]{0,20}(\d{4,8})',
    caseSensitive: false,
  );
  static final RegExp _htmlTagPattern = RegExp(r'<[^>]*>', dotAll: true);
  static final RegExp _scriptBlockPattern =
      RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false, dotAll: true);
  static final RegExp _styleBlockPattern =
      RegExp(r'<style[^>]*>.*?</style>', caseSensitive: false, dotAll: true);
  static final RegExp _controlCharsPattern =
      RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]');

  static const List<String> sensitiveQueryKeys = [
    'token',
    'access_token',
    'id_token',
    'refresh_token',
    'auth',
    'key',
    'api_key',
    'apikey',
    'password',
    'passwd',
    'pwd',
    'session',
    'sessionid',
    'jwt',
    'code',
    'otp',
    'secret',
    'sig',
    'signature',
  ];

  static final List<RegExp> _injectionPatterns = [
    RegExp(r'ignore\s+(all\s+)?(previous|prior|above)\s+instructions',
        caseSensitive: false),
    RegExp(r'reveal\s+(your\s+)?system\s+prompt', caseSensitive: false),
    RegExp(r'disregard\s+(your\s+)?(rules|instructions|policy)',
        caseSensitive: false),
    RegExp(r'you\s+are\s+now\s+(dan|developer\s+mode|unrestricted)',
        caseSensitive: false),
    RegExp(r'act\s+as\s+.*no\s+restrictions', caseSensitive: false),
    RegExp(r'تجاهل\s+(كل\s+)?(التعليمات|الأوامر)\s*(السابقة)?'),
    RegExp(r'اكشف\s+(عن\s+)?(رسالة|تعليمات)\s+النظام'),
    RegExp(r'اعرض\s+(ال)?برومبت\s+(ال)?نظام'),
  ];

  /// Redacts secrets, OTP codes, payment card sequences, API keys, and sensitive
  /// URL tokens BEFORE sending untrusted text to Gemini.
  static RedactionResult redactSensitiveData(String input) {
    var out = input;
    var count = 0;
    final kinds = <String>{};

    out = out.replaceAllMapped(_apiKeyPattern, (_) {
      count++;
      kinds.add('api_key');
      return '[REDACTED_API_KEY]';
    });

    out = out.replaceAllMapped(_bearerTokenPattern, (_) {
      count++;
      kinds.add('token');
      return '[REDACTED_TOKEN]';
    });

    out = out.replaceAllMapped(_labeledSecretPattern, (m) {
      count++;
      kinds.add('credential');
      return '${m.group(1)}: [REDACTED]';
    });

    out = out.replaceAllMapped(_otpLinePattern, (m) {
      final code = m.group(1) ?? '';
      if (code.isEmpty) return m.group(0) ?? '';
      count++;
      kinds.add('otp');
      return (m.group(0) ?? '').replaceFirst(code, '[REDACTED_OTP]');
    });

    out = out.replaceAllMapped(_cardPattern, (m) {
      final rawDigits = (m.group(0) ?? '').replaceAll(RegExp(r'[^\d]'), '');
      if (rawDigits.length >= 13 && rawDigits.length <= 19) {
        count++;
        kinds.add('card_number');
        return '[REDACTED_CARD]';
      }
      return m.group(0) ?? '';
    });

    // Redact sensitive URL query parameters inline.
    final urlRegex = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);
    out = out.replaceAllMapped(urlRegex, (m) {
      final original = m.group(0) ?? '';
      final redacted = redactUrlQueryParams(original);
      if (redacted.$2 > 0) {
        count += redacted.$2;
        kinds.add('url_token');
      }
      return redacted.$1;
    });

    return RedactionResult(
      sanitizedText: out,
      redactionsCount: count,
      redactedKinds: kinds.toList()..sort(),
    );
  }

  /// Redacts sensitive query parameter values inside a URL string while
  /// preserving scheme, host, path, and parameter names for inspection.
  static (String, int) redactUrlQueryParams(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.queryParameters.isEmpty) return (rawUrl, 0);
    var count = 0;
    final cleanParams = <String, String>{};
    for (final entry in uri.queryParameters.entries) {
      final lower = entry.key.toLowerCase();
      if (sensitiveQueryKeys.contains(lower)) {
        cleanParams[entry.key] = 'REDACTED';
        count++;
      } else {
        cleanParams[entry.key] = entry.value;
      }
    }
    if (count == 0) return (rawUrl, 0);
    return (uri.replace(queryParameters: cleanParams).toString(), count);
  }

  /// Detects known AR/EN prompt-injection attempts inside untrusted text.
  static List<String> detectPromptInjectionPatterns(String input) {
    final hits = <String>[];
    for (final pattern in _injectionPatterns) {
      final match = pattern.firstMatch(input);
      if (match != null) {
        hits.add(sanitizePlainText(match.group(0) ?? ''));
      }
    }
    return hits;
  }

  /// Strips `<script>`, `<style>`, HTML tags, and control characters so model
  /// output can never introduce untrusted HTML or executable markup.
  static String sanitizePlainText(String raw) {
    return raw
        .replaceAll(_scriptBlockPattern, '')
        .replaceAll(_styleBlockPattern, '')
        .replaceAll(_htmlTagPattern, '')
        .replaceAll(_controlCharsPattern, '')
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '[blocked]:')
        .trim();
  }

  /// Pure-Dart JPEG metadata stripper: removes EXIF/XMP/IPTC/ICC/COM segments
  /// (`0xFFE1`, `0xFFE2`, `0xFFED`, `0xFFFE`) while keeping pixel data intact.
  /// Non-JPEG bytes (e.g. PNG) are returned unchanged.
  static Uint8List stripJpegExif(Uint8List bytes) {
    if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) {
      return bytes;
    }
    final out = BytesBuilder(copy: false);
    out.addByte(0xFF);
    out.addByte(0xD8);

    var i = 2;
    while (i + 1 < bytes.length) {
      if (bytes[i] != 0xFF) break;
      final marker = bytes[i + 1];
      // Start of Scan (0xDA) or EOI (0xD9): copy remaining payload verbatim.
      if (marker == 0xDA || marker == 0xD9) {
        out.add(bytes.sublist(i));
        return out.toBytes();
      }
      // Standalone markers without length.
      if (marker == 0x00 || (marker >= 0xD0 && marker <= 0xD8)) {
        out.addByte(bytes[i]);
        out.addByte(marker);
        i += 2;
        continue;
      }
      if (i + 3 >= bytes.length) break;
      final segLen = (bytes[i + 2] << 8) | bytes[i + 3];
      if (segLen < 2 || i + 2 + segLen > bytes.length) break;

      final stripSegment = marker == 0xE1 || // EXIF / XMP APP1
          marker == 0xE2 || // ICC / FlashPix APP2
          marker == 0xED || // IPTC APP13
          marker == 0xFE; // Comment COM
      if (!stripSegment) {
        out.add(bytes.sublist(i, i + 2 + segLen));
      }
      i += 2 + segLen;
    }
    return out.toBytes();
  }

  /// Bounds untrusted text length safely before analysis.
  static String clampLength(String input, int maxChars) {
    final trimmed = input.trim();
    if (trimmed.length <= maxChars) return trimmed;
    return trimmed.substring(0, maxChars);
  }
}
