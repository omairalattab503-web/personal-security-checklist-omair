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

class ImageSanitizationResult {
  const ImageSanitizationResult({
    required this.ok,
    this.sanitizedBytes,
    this.mimeType,
    this.width,
    this.height,
    this.errorCode,
  });

  final bool ok;
  final Uint8List? sanitizedBytes;
  final String? mimeType;
  final int? width;
  final int? height;
  final String? errorCode;
}

/// Privacy-first preprocessing, OWASP prompt-injection detection, JPEG/PNG
/// magic-byte validation + dimension caps + metadata stripping, and untrusted
/// HTML sanitization for BASIRAH AI.
class BasirahPrivacyGuard {
  const BasirahPrivacyGuard._();

  static const int maxMessageChars = 4000;
  static const int maxUrlChars = 2048;
  static const int maxSituationChars = 3000;
  static const int maxImageBytes = 2 * 1024 * 1024; // 2 MB
  static const int maxImageDimension = 4096;

  static final RegExp _apiKeyPattern = RegExp(
    r'\b(?:AIza[0-9A-Za-z\-_]{20,}|sk-[0-9A-Za-z\-_]{20,}|ghp_[0-9A-Za-z]{20,}|AKIA[0-9A-Z]{16})\b',
  );
  static final RegExp _jwtPattern = RegExp(
    r'\beyJ[A-Za-z0-9\-_]{10,}\.eyJ[A-Za-z0-9\-_]{10,}\.[A-Za-z0-9\-_]{10,}\b',
  );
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

  static const _arabicIndicDigits = '٠١٢٣٤٥٦٧٨٩';
  static const _extendedArabicDigits = '۰۱۲۳۴۵۶۷۸۹';

  /// Normalizes Arabic-Indic (`٠-٩`) and Extended Arabic-Indic (`۰-۹`) digits
  /// to ASCII `0-9` so redaction regexes catch localized OTPs & card numbers.
  static String normalizeArabicDigits(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final idx1 = _arabicIndicDigits.indexOf(ch);
      if (idx1 >= 0) {
        buf.write(idx1);
        continue;
      }
      final idx2 = _extendedArabicDigits.indexOf(ch);
      if (idx2 >= 0) {
        buf.write(idx2);
        continue;
      }
      buf.write(ch);
    }
    return buf.toString();
  }

  /// Redacts secrets, OTP codes (EN & Arabic-Indic digits), payment cards,
  /// API keys, JWTs, bearer tokens, and URL `userInfo`/token params BEFORE
  /// sending untrusted text to Gemini.
  static RedactionResult redactSensitiveData(String input) {
    var out = normalizeArabicDigits(input);
    var count = 0;
    final kinds = <String>{};

    out = out.replaceAllMapped(_apiKeyPattern, (_) {
      count++;
      kinds.add('api_key');
      return '[REDACTED_API_KEY]';
    });

    out = out.replaceAllMapped(_jwtPattern, (_) {
      count++;
      kinds.add('token');
      return '[REDACTED_JWT]';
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

    // Redact sensitive URL userInfo, query parameters, and fragment tokens inline.
    final urlRegex = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);
    out = out.replaceAllMapped(urlRegex, (m) {
      final original = m.group(0) ?? '';
      final redacted = redactUrlQueryParams(original);
      if (redacted.$1 != original || redacted.$2 > 0) {
        count += redacted.$2 > 0 ? redacted.$2 : 1;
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

  /// Strips `userInfo` (`user:pass@`), redacts sensitive query parameter values,
  /// and redacts sensitive fragment keys (`#access_token=...`) in a URL string.
  static (String, int) redactUrlQueryParams(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return (rawUrl, 0);

    var paramCount = 0;
    var userInfoStripped = false;
    var updated = uri;

    if (updated.userInfo.isNotEmpty) {
      updated = updated.replace(userInfo: '');
      userInfoStripped = true;
    }

    if (updated.queryParameters.isNotEmpty) {
      var qCount = 0;
      final cleanParams = <String, String>{};
      for (final entry in updated.queryParameters.entries) {
        final lower = entry.key.toLowerCase();
        if (sensitiveQueryKeys.contains(lower)) {
          cleanParams[entry.key] = 'REDACTED';
          qCount++;
        } else {
          cleanParams[entry.key] = entry.value;
        }
      }
      if (qCount > 0) {
        paramCount += qCount;
        updated = updated.replace(queryParameters: cleanParams);
      }
    }

    if (updated.fragment.isNotEmpty && updated.fragment.contains('=')) {
      final parts = updated.fragment.split('&');
      var fCount = 0;
      final cleanParts = <String>[];
      for (final part in parts) {
        final eq = part.indexOf('=');
        if (eq > 0) {
          final k = part.substring(0, eq).toLowerCase();
          if (sensitiveQueryKeys.contains(k)) {
            cleanParts.add('${part.substring(0, eq)}=REDACTED');
            fCount++;
            continue;
          }
        }
        cleanParts.add(part);
      }
      if (fCount > 0) {
        paramCount += fCount;
        updated = updated.replace(fragment: cleanParts.join('&'));
      }
    }

    if (paramCount == 0 && !userInfoStripped) return (rawUrl, 0);
    return (updated.toString(), paramCount);
  }

  /// Detects known AR/EN prompt-injection attempts inside untrusted text.
  static List<String> detectPromptInjectionPatterns(String input) {
    final normalized = normalizeArabicDigits(input)
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u200B-\u200F\uFEFF]'), '');
    final hits = <String>[];
    for (final pattern in _injectionPatterns) {
      final match = pattern.firstMatch(normalized);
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

  /// Validates actual image format via magic bytes (JPEG or PNG only), enforces
  /// byte & dimension limits (`<= 2 MB`, `1..4096 px`), and strips EXIF/XMP/IPTC/
  /// ICC/COM metadata from JPEG and `eXIf`/`tEXt`/`iTXt`/`zTXt`/`tIME`/`pHYs`/
  /// `iCCP` chunks from PNG.
  static ImageSanitizationResult validateAndSanitizeImage(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const ImageSanitizationResult(ok: false, errorCode: 'empty_image');
    }
    if (bytes.length > maxImageBytes) {
      return const ImageSanitizationResult(ok: false, errorCode: 'oversized');
    }

    // PNG signature: 89 50 4E 47 0D 0A 1A 0A
    if (_isPng(bytes)) {
      final dims = _parsePngDimensions(bytes);
      if (dims == null ||
          dims.$1 < 1 ||
          dims.$2 < 1 ||
          dims.$1 > maxImageDimension ||
          dims.$2 > maxImageDimension) {
        return const ImageSanitizationResult(
          ok: false,
          errorCode: 'invalid_png_dimensions',
        );
      }
      final stripped = stripPngMetadata(bytes);
      if (stripped == null) {
        return const ImageSanitizationResult(
          ok: false,
          errorCode: 'malformed_png',
        );
      }
      return ImageSanitizationResult(
        ok: true,
        sanitizedBytes: stripped,
        mimeType: 'image/png',
        width: dims.$1,
        height: dims.$2,
      );
    }

    // JPEG signature: FF D8 FF
    if (_isJpeg(bytes)) {
      final dims = _parseJpegDimensions(bytes);
      if (dims == null ||
          dims.$1 < 1 ||
          dims.$2 < 1 ||
          dims.$1 > maxImageDimension ||
          dims.$2 > maxImageDimension) {
        return const ImageSanitizationResult(
          ok: false,
          errorCode: 'invalid_jpeg_dimensions',
        );
      }
      final stripped = stripJpegExif(bytes);
      return ImageSanitizationResult(
        ok: true,
        sanitizedBytes: stripped,
        mimeType: 'image/jpeg',
        width: dims.$1,
        height: dims.$2,
      );
    }

    return const ImageSanitizationResult(
      ok: false,
      errorCode: 'unsupported_format',
    );
  }

  static bool _isPng(Uint8List b) =>
      b.length >= 24 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47 &&
      b[4] == 0x0D &&
      b[5] == 0x0A &&
      b[6] == 0x1A &&
      b[7] == 0x0A;

  static bool _isJpeg(Uint8List b) =>
      b.length >= 4 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;

  static (int, int)? _parsePngDimensions(Uint8List b) {
    if (b.length < 24) return null;
    // First chunk must be IHDR (length 13)
    final len = (b[8] << 24) | (b[9] << 16) | (b[10] << 8) | b[11];
    if (len < 13) return null;
    if (b[12] != 0x49 || b[13] != 0x48 || b[14] != 0x44 || b[15] != 0x52) {
      return null;
    }
    final w = (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19];
    final h = (b[20] << 24) | (b[21] << 16) | (b[22] << 8) | b[23];
    return (w, h);
  }

  static (int, int)? _parseJpegDimensions(Uint8List b) {
    var i = 2;
    while (i + 1 < b.length) {
      if (b[i] != 0xFF) return null;
      var marker = b[i + 1];
      while (marker == 0xFF && i + 2 < b.length) {
        i++;
        marker = b[i + 1];
      }
      if (marker == 0xDA || marker == 0xD9) break;
      if (marker == 0x00 || (marker >= 0xD0 && marker <= 0xD8)) {
        i += 2;
        continue;
      }
      if (i + 3 >= b.length) return null;
      final segLen = (b[i + 2] << 8) | b[i + 3];
      if (segLen < 2 || i + 2 + segLen > b.length) return null;
      final isSof = (marker >= 0xC0 && marker <= 0xC3) ||
          (marker >= 0xC5 && marker <= 0xC7) ||
          (marker >= 0xC9 && marker <= 0xCB) ||
          (marker >= 0xCD && marker <= 0xCF);
      if (isSof && segLen >= 7 && i + 8 < b.length) {
        final h = (b[i + 5] << 8) | b[i + 6];
        final w = (b[i + 7] << 8) | b[i + 8];
        return (w, h);
      }
      i += 2 + segLen;
    }
    return null;
  }

  static const Set<String> _safePngChunks = {
    'IHDR',
    'PLTE',
    'IDAT',
    'IEND',
    'tRNS',
    'gAMA',
    'sRGB',
    'cHRM',
  };

  /// Pure-Dart PNG metadata stripper: keeps ONLY critical/color-safe chunks
  /// and strips `eXIf`, `tEXt`, `iTXt`, `zTXt`, `tIME`, `pHYs`, `iCCP`, and
  /// any unknown ancillary chunk. Returns `null` if structurally malformed.
  static Uint8List? stripPngMetadata(Uint8List bytes) {
    if (!_isPng(bytes)) return null;
    final out = BytesBuilder(copy: false);
    out.add(bytes.sublist(0, 8));
    var i = 8;
    var sawIhdr = false;
    var sawIend = false;

    while (i + 12 <= bytes.length) {
      final length = (bytes[i] << 24) |
          (bytes[i + 1] << 16) |
          (bytes[i + 2] << 8) |
          bytes[i + 3];
      if (length < 0 || i + 12 + length > bytes.length) return null;
      final type = String.fromCharCodes(bytes.sublist(i + 4, i + 8));
      final chunkEnd = i + 12 + length;

      if (type == 'IHDR') sawIhdr = true;
      if (_safePngChunks.contains(type)) {
        out.add(bytes.sublist(i, chunkEnd));
      }
      if (type == 'IEND') {
        sawIend = true;
        break;
      }
      i = chunkEnd;
    }

    if (!sawIhdr || !sawIend) return null;
    return out.toBytes();
  }

  /// Pure-Dart JPEG metadata stripper: removes EXIF/XMP/IPTC/ICC/COM and
  /// non-JFIF APP segments (`0xFFE1`–`0xFFEF`, `0xFFFE`) while keeping pixel
  /// data intact. Non-JPEG bytes are returned unchanged for backward
  /// compatibility with direct callers; prefer [validateAndSanitizeImage].
  static Uint8List stripJpegExif(Uint8List bytes) {
    if (!_isJpeg(bytes)) {
      return bytes;
    }
    final out = BytesBuilder(copy: false);
    out.addByte(0xFF);
    out.addByte(0xD8);

    var i = 2;
    while (i + 1 < bytes.length) {
      if (bytes[i] != 0xFF) break;
      final marker = bytes[i + 1];
      if (marker == 0xDA || marker == 0xD9) {
        out.add(bytes.sublist(i));
        return out.toBytes();
      }
      if (marker == 0x00 || (marker >= 0xD0 && marker <= 0xD8)) {
        out.addByte(bytes[i]);
        out.addByte(marker);
        i += 2;
        continue;
      }
      if (i + 3 >= bytes.length) break;
      final segLen = (bytes[i + 2] << 8) | bytes[i + 3];
      if (segLen < 2 || i + 2 + segLen > bytes.length) break;

      final stripSegment =
          (marker >= 0xE1 && marker <= 0xEF) || // APP1..APP15 (EXIF/XMP/ICC/IPTC)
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
