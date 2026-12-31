import 'package:url_launcher/url_launcher.dart';

/// Opens external links safely, permitting only https, http, and mailto schemes.
class LinkLauncher {
  static const _allowedSchemes = {'https', 'http', 'mailto'};

  static Future<bool> openExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !_allowedSchemes.contains(uri.scheme.toLowerCase())) {
      return false;
    }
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
