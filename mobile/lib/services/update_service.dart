import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../data/models/update_manifest.dart';

class DeviceUpdateInfo {
  const DeviceUpdateInfo({
    required this.abis,
    required this.cacheDir,
    required this.sdkInt,
  });

  final List<String> abis;
  final String cacheDir;
  final int sdkInt;
}

/// Safe wrapper over Android native updater MethodChannel & connectivity EventChannel.
class NativeUpdaterBridge {
  static const _methodChannel = MethodChannel('com.nexaryx.security/updater');
  static const _eventChannel = EventChannel('com.nexaryx.security/connectivity');

  Future<DeviceUpdateInfo?> getDeviceInfo() async {
    try {
      final result = await _methodChannel.invokeMapMethod<String, dynamic>('getDeviceInfo');
      if (result == null) return null;
      final abis = (result['abis'] as List?)?.map((e) => e.toString()).toList() ?? const [];
      final cacheDir = (result['cacheDir'] ?? '').toString();
      final sdkInt = (result['sdkInt'] as num?)?.toInt() ?? 0;
      if (cacheDir.isEmpty) return null;
      return DeviceUpdateInfo(abis: abis, cacheDir: cacheDir, sdkInt: sdkInt);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    try {
      return await _methodChannel.invokeMethod<bool>('canRequestPackageInstalls') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> openInstallPermissionSettings() async {
    try {
      return await _methodChannel.invokeMethod<bool>('openInstallPermissionSettings') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> installApk(String filePath) async {
    try {
      return await _methodChannel.invokeMethod<bool>('installApk', {'path': filePath}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Stream<bool> get connectivityStream {
    try {
      return _eventChannel
          .receiveBroadcastStream()
          .map((event) => event == true)
          .handleError((_) {});
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }
}

/// SHA-256 helpers for verifying downloaded APKs and content bundles.
bool verifySha256Bytes(List<int> bytes, String expectedHex) {
  final actual = sha256.convert(bytes).toString().toLowerCase();
  return actual == expectedHex.trim().toLowerCase();
}

Future<bool> verifySha256File(File file, String expectedHex) async {
  if (!file.existsSync()) return false;
  final digest = await sha256.bind(file.openRead()).first;
  return digest.toString().toLowerCase() == expectedHex.trim().toLowerCase();
}

class UpdateHttpService {
  UpdateHttpService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<UpdateManifest?> fetchManifest() async {
    final uri = Uri.parse(UpdateManifest.latestManifestUrl);
    final response = await _client.get(
      uri,
      headers: const {'Accept': 'application/json', 'Cache-Control': 'no-cache'},
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return null;
    return UpdateManifest.tryParse(decoded);
  }

  Future<String?> downloadVerifiedContent(UpdateArtifact artifact) async {
    final response = await _client
        .get(Uri.parse(artifact.url))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return null;
    if (!verifySha256Bytes(response.bodyBytes, artifact.sha256)) return null;
    return utf8.decode(response.bodyBytes);
  }

  Future<File?> downloadVerifiedApk({
    required UpdateArtifact artifact,
    required String targetPath,
    required void Function(double progress) onProgress,
  }) async {
    final partFile = File('$targetPath.part');
    final finalFile = File(targetPath);

    try {
      if (partFile.existsSync()) partFile.deleteSync();
      final request = http.Request('GET', Uri.parse(artifact.url));
      final streamed = await _client.send(request).timeout(const Duration(seconds: 30));
      if (streamed.statusCode != 200) return null;

      final totalBytes = (streamed.contentLength ?? 0) > 0
          ? streamed.contentLength!
          : artifact.size;
      var received = 0;

      final sink = partFile.openWrite();
      try {
        await for (final chunk in streamed.stream.timeout(const Duration(seconds: 45))) {
          sink.add(chunk);
          received += chunk.length;
          if (totalBytes > 0) {
            onProgress((received / totalBytes).clamp(0.0, 1.0));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      final ok = await verifySha256File(partFile, artifact.sha256);
      if (!ok) {
        if (partFile.existsSync()) partFile.deleteSync();
        return null;
      }

      if (finalFile.existsSync()) finalFile.deleteSync();
      return await partFile.rename(finalFile.path);
    } catch (_) {
      if (partFile.existsSync()) {
        try {
          partFile.deleteSync();
        } catch (_) {}
      }
      return null;
    }
  }

  void dispose() {
    _client.close();
  }
}
