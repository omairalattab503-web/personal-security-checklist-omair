/// Typed manifest published at `releases/latest/download/update.json`.
class UpdateArtifact {
  const UpdateArtifact({
    required this.url,
    required this.sha256,
    this.size = 0,
  });

  static const maxArtifactBytes = 85 * 1024 * 1024;

  final String url;
  final String sha256;
  final int size;

  static UpdateArtifact? tryParse(Object? raw, String allowedPrefix) {
    if (raw is! Map) return null;
    final url = (raw['url'] ?? '').toString().trim();
    final sha = (raw['sha256'] ?? '').toString().trim().toLowerCase();
    final size = (raw['size'] as num?)?.toInt() ?? 0;

    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.userInfo.isNotEmpty) {
      return null;
    }
    if (!url.startsWith(allowedPrefix)) return null;
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) return null;
    if (size < 0 || size > maxArtifactBytes) return null;

    return UpdateArtifact(url: url, sha256: sha, size: size);
  }
}

class UpdateManifest {
  const UpdateManifest({
    required this.version,
    required this.buildNumber,
    required this.tag,
    required this.releaseUrl,
    required this.arm64Apk,
    required this.universalApk,
    this.content,
  });

  static const trustedRepoPrefix =
      'https://github.com/omairalattab503-web/personal-security-checklist-omair/';
  static const latestManifestUrl =
      '${trustedRepoPrefix}releases/latest/download/update.json';

  final String version;
  final int buildNumber;
  final String tag;
  final String releaseUrl;
  final UpdateArtifact? arm64Apk;
  final UpdateArtifact? universalApk;
  final UpdateArtifact? content;

  /// Picks the lean `arm64-v8a` APK when supported, otherwise `universal`.
  UpdateArtifact? selectApk(List<String> supportedAbis) {
    final hasArm64 = supportedAbis.any((abi) => abi.toLowerCase() == 'arm64-v8a');
    if (hasArm64 && arm64Apk != null) return arm64Apk;
    return universalApk ?? arm64Apk;
  }

  static UpdateManifest? tryParse(Map<String, dynamic> json) {
    if (json['app'] != 'nexaryx-security') return null;
    if (json['schemaVersion'] != null && (json['schemaVersion'] as num?)?.toInt() != 1) {
      return null;
    }

    final version = (json['version'] ?? '').toString().trim();
    final buildNumber = (json['buildNumber'] as num?)?.toInt() ?? 0;
    final tag = (json['tag'] ?? '').toString().trim();
    final releaseUrl = (json['releaseUrl'] ?? '').toString().trim();

    if (version.isEmpty || buildNumber <= 0) return null;
    final releaseUri = Uri.tryParse(releaseUrl);
    if (releaseUri == null ||
        releaseUri.scheme.toLowerCase() != 'https' ||
        releaseUri.userInfo.isNotEmpty ||
        !releaseUrl.startsWith(trustedRepoPrefix)) {
      return null;
    }

    final apksRaw = json['apks'];
    UpdateArtifact? arm64;
    UpdateArtifact? universal;
    if (apksRaw is Map) {
      arm64 = UpdateArtifact.tryParse(apksRaw['arm64-v8a'], trustedRepoPrefix);
      universal = UpdateArtifact.tryParse(apksRaw['universal'], trustedRepoPrefix);
    }

    final content = UpdateArtifact.tryParse(json['content'], trustedRepoPrefix);
    if (arm64 == null && universal == null && content == null) return null;

    return UpdateManifest(
      version: version,
      buildNumber: buildNumber,
      tag: tag,
      releaseUrl: releaseUrl,
      arm64Apk: arm64,
      universalApk: universal,
      content: content,
    );
  }
}
