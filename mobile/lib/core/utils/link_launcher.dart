import 'package:url_launcher/url_launcher.dart';

/// Opens external links safely, permitting only https, http, and mailto schemes.
class LinkLauncher {
  static const maxUrlLength = 2048;
  static final _controlChars = RegExp(r'[\x00-\x1F\x7F]');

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
