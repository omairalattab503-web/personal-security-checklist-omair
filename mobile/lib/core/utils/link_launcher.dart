import 'package:url_launcher/url_launcher.dart';

/// Opens external links safely, permitting only https, http, mailto, tel, and sms schemes.
class LinkLauncher {
  static const maxUrlLength = 2048;
  static final _controlChars = RegExp(r'[\x00-\x1F\x7F]');
  static final _nonPhoneChars = RegExp(r'[^\d+]');

  static bool isSafeExternalUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || trimmed.length > maxUrlLength) return false;
    if (_controlChars.hasMatch(trimmed)) return false;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'https' || scheme == 'http') {
      return uri.hasAuthority && uri.host.isNotEmpty && uri.userInfo.isEmpty;
    }
    if (scheme == 'mailto') {
      return uri.path.isNotEmpty && !uri.path.contains('\n') && !uri.path.contains('\r');
    }
    return false;
  }

  /// Keeps only an optional leading `+` and digits; returns empty if invalid.
  static String sanitizePhoneNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || _controlChars.hasMatch(trimmed)) return '';
    final hasLeadingPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(_nonPhoneChars, '').replaceAll('+', '');
    final normalized = hasLeadingPlus ? '+$digits' : digits;
    if (digits.length < 3 || normalized.length > 20) return '';
    return normalized;
  }

  /// Launches the native phone dialer. Callers MUST obtain explicit user confirmation first.
  static Future<bool> openDialer(String phoneNumber) async {
    final sanitized = sanitizePhoneNumber(phoneNumber);
    if (sanitized.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: sanitized);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Launches the native SMS composer with a prepared message.
  /// Callers MUST obtain explicit user confirmation first. Never auto-sends.
  static Future<bool> openSmsComposer(String body, {String? phoneNumber}) async {
    final cleanBody = body.replaceAll('\x00', '').trim();
    if (cleanBody.isEmpty) return false;
    final sanitizedPhone = phoneNumber == null ? '' : sanitizePhoneNumber(phoneNumber);
    final uri = Uri(
      scheme: 'sms',
      path: sanitizedPhone,
      queryParameters: {'body': cleanBody},
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openExternal(String rawUrl) async {
    if (!isSafeExternalUrl(rawUrl)) return false;
    final uri = Uri.parse(rawUrl.trim());
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static String hostLabel(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.host.isEmpty) return rawUrl;
    return uri.host;
  }
}
