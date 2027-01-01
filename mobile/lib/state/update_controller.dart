import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/models/bundle_models.dart';
import '../data/models/update_manifest.dart';
import '../data/repositories/content_repository.dart';
import '../services/update_service.dart';
import 'app_controller.dart';

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  awaitingPermission,
  error,
}

class UpdateController extends ChangeNotifier {
  UpdateController({
    required this.appController,
    required this.contentRepository,
    NativeUpdaterBridge? bridge,
    UpdateHttpService? httpService,
    bool? isPlayDistribution,
  })  : _bridge = bridge ?? NativeUpdaterBridge(),
        _http = httpService ?? UpdateHttpService(),
        _isPlayDistribution = isPlayDistribution ?? isPlayChannel;

  static const currentVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
  static const currentBuildNumber = int.fromEnvironment('APP_BUILD_NUMBER', defaultValue: 1);
  static const distributionChannel = String.fromEnvironment('DISTRIBUTION_CHANNEL', defaultValue: 'direct');
  static bool get isPlayChannel => distributionChannel.toLowerCase() == 'play';

  final AppController appController;
  final ContentRepository contentRepository;
  final NativeUpdaterBridge _bridge;
  final UpdateHttpService _http;
  final bool _isPlayDistribution;

  bool get isPlayDistribution => _isPlayDistribution;

  StreamSubscription<bool>? _connectivitySub;
  DateTime? _lastCheckAt;
  bool _checking = false;
  bool _autoPromptedForBuild = false;

  UpdateStatus _status = UpdateStatus.idle;
  UpdateManifest? _manifest;
  double _downloadProgress = 0;
  String? _downloadedApkPath;
  bool _contentJustUpdated = false;
  bool _dismissedBanner = false;

  UpdateStatus get status => _status;
  UpdateManifest? get manifest => _manifest;
  double get downloadProgress => _downloadProgress;
  String? get downloadedApkPath => _downloadedApkPath;
  bool get contentJustUpdated => _contentJustUpdated;
  bool get showBanner {
    if (_isPlayDistribution || _dismissedBanner) return false;
    return switch (_status) {
      UpdateStatus.downloading ||
      UpdateStatus.readyToInstall ||
      UpdateStatus.awaitingPermission ||
      UpdateStatus.available =>
        true,
      _ => false,
    };
  }

  void dismissBanner() {
    _dismissedBanner = true;
    notifyListeners();
  }

  void consumeContentUpdatedFlag() {
    _contentJustUpdated = false;
  }

  Future<void> start() async {
    if (_isPlayDistribution) {
      // Play distribution builds never download or install external APKs.
      // Only run silent content bundle sync when enabled.
      unawaited(checkForUpdates(automatic: true));
      return;
    }
    await _cleanupOldApks();
    _connectivitySub ??= _bridge.connectivityStream.listen((connected) {
      if (connected && appController.autoUpdateEnabled) {
        final now = DateTime.now();
        if (_lastCheckAt == null || now.difference(_lastCheckAt!).inSeconds >= 20) {
          checkForUpdates(automatic: true);
        }
      }
    });
    // Immediate automatic check on launch (silent when offline)
    unawaited(checkForUpdates(automatic: true));
  }

  Future<void> onAppResumed() async {
    if (_status == UpdateStatus.awaitingPermission && _downloadedApkPath != null) {
      final allowed = await _bridge.canRequestPackageInstalls();
      if (allowed) {
        await installDownloadedApk();
        return;
      }
    }
    if (!appController.autoUpdateEnabled) return;
    final last = _lastCheckAt;
    if (last == null || DateTime.now().difference(last).inMinutes >= 15) {
      unawaited(checkForUpdates(automatic: true));
    }
  }

  Future<void> checkForUpdates({required bool automatic}) async {
    if (_checking || _status == UpdateStatus.downloading) return;
    _checking = true;
    _lastCheckAt = DateTime.now();

    if (!automatic) {
      _dismissedBanner = false;
      _status = UpdateStatus.checking;
      notifyListeners();
    }

    try {
      final manifest = await _http.fetchManifest();
      if (manifest == null) {
        _status = automatic ? UpdateStatus.idle : UpdateStatus.error;
        notifyListeners();
        return;
      }

      _manifest = manifest;

      // 1) Silent OTA content sync (checklists & articles update immediately)
      final contentArtifact = manifest.content;
      if (contentArtifact != null && appController.autoUpdateEnabled) {
        await _syncContentSilently(contentArtifact);
      } else if (contentArtifact != null && !automatic) {
        await _syncContentSilently(contentArtifact);
      }

      // 2) Signed APK self-update check (DIRECT distribution only; disabled on Google Play)
      if (_isPlayDistribution) {
        _status = automatic ? UpdateStatus.idle : UpdateStatus.upToDate;
        notifyListeners();
        return;
      }

      if (manifest.buildNumber > currentBuildNumber) {
        _dismissedBanner = false;
        final existingPath = await _findVerifiedLocalApk(manifest);
        if (existingPath != null) {
          _downloadedApkPath = existingPath;
          _status = UpdateStatus.readyToInstall;
          notifyListeners();
          if (automatic && !_autoPromptedForBuild) {
            _autoPromptedForBuild = true;
            await installDownloadedApk();
          }
          return;
        }

        if (automatic && appController.autoUpdateEnabled) {
          _checking = false;
          await downloadAndInstall(manifest, autoLaunchInstaller: true);
          return;
        }

        _status = UpdateStatus.available;
        notifyListeners();
        return;
      }

      _status = automatic ? UpdateStatus.idle : UpdateStatus.upToDate;
      notifyListeners();
    } catch (_) {
      _status = automatic ? UpdateStatus.idle : UpdateStatus.error;
      notifyListeners();
    } finally {
      _checking = false;
    }
  }

  Future<void> downloadAndInstall(
    UpdateManifest manifest, {
    bool autoLaunchInstaller = true,
  }) async {
    if (_isPlayDistribution || _status == UpdateStatus.downloading) return;

    final deviceInfo = await _bridge.getDeviceInfo();
    final apkArtifact = manifest.selectApk(deviceInfo?.abis ?? const ['arm64-v8a']);
    if (deviceInfo == null || apkArtifact == null) {
      _manifest = manifest;
      _status = UpdateStatus.available;
      notifyListeners();
      return;
    }

    _manifest = manifest;
    _dismissedBanner = false;
    _downloadProgress = 0;
    _status = UpdateStatus.downloading;
    notifyListeners();

    final targetPath = '${deviceInfo.cacheDir}/nexaryx-${manifest.buildNumber}.apk';
    final file = await _http.downloadVerifiedApk(
      artifact: apkArtifact,
      targetPath: targetPath,
      onProgress: (progress) {
        if ((progress - _downloadProgress).abs() >= 0.02 || progress >= 1.0) {
          _downloadProgress = progress;
          notifyListeners();
        }
      },
    );

    if (file == null) {
      _status = UpdateStatus.error;
      notifyListeners();
      return;
    }

    _downloadedApkPath = file.path;
    _downloadProgress = 1.0;
    _status = UpdateStatus.readyToInstall;
    notifyListeners();

    if (autoLaunchInstaller) {
      _autoPromptedForBuild = true;
      await installDownloadedApk();
    }
  }

  Future<void> installDownloadedApk() async {
    if (_isPlayDistribution) return;
    final path = _downloadedApkPath;
    if (path == null) return;

    final allowed = await _bridge.canRequestPackageInstalls();
    if (!allowed) {
      _dismissedBanner = false;
      _status = UpdateStatus.awaitingPermission;
      notifyListeners();
      return;
    }

    final ok = await _bridge.installApk(path);
    _status = ok ? UpdateStatus.readyToInstall : UpdateStatus.error;
    notifyListeners();
  }

  Future<void> openInstallPermissionSettings() async {
    if (_isPlayDistribution) return;
    await _bridge.openInstallPermissionSettings();
  }

  Future<void> _syncContentSilently(UpdateArtifact artifact) async {
    try {
      final cachedSha = await contentRepository.getCachedBundleSha256();
      if (cachedSha == artifact.sha256.toLowerCase()) return;

      final rawJson = await _http.downloadVerifiedContent(artifact);
      if (rawJson == null) return;

      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final nextBundle = NexaryxBundle.fromJson(decoded);
      if (nextBundle.sections.isEmpty || nextBundle.totalItems == 0) return;

      await contentRepository.saveCachedBundle(rawJson, artifact.sha256);
      appController.applyUpdatedBundle(nextBundle);
      _contentJustUpdated = true;
      notifyListeners();
    } catch (_) {
      // Never disturb the user if silent content sync fails.
    }
  }

  Future<String?> _findVerifiedLocalApk(UpdateManifest manifest) async {
    final deviceInfo = await _bridge.getDeviceInfo();
    final apkArtifact = manifest.selectApk(deviceInfo?.abis ?? const []);
    if (deviceInfo == null || apkArtifact == null) return null;
    final file = File('${deviceInfo.cacheDir}/nexaryx-${manifest.buildNumber}.apk');
    if (!file.existsSync()) return null;
    final valid = await verifySha256File(file, apkArtifact.sha256);
    if (!valid) {
      try {
        file.deleteSync();
      } catch (_) {}
      return null;
    }
    return file.path;
  }

  Future<void> _cleanupOldApks() async {
    try {
      final info = await _bridge.getDeviceInfo();
      if (info == null) return;
      final dir = Directory(info.cacheDir);
      if (!dir.existsSync()) return;
      final pattern = RegExp(r'^nexaryx-(\d+)\.apk(?:\.part)?$');
      for (final entity in dir.listSync()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        final match = pattern.firstMatch(name);
        if (match == null) continue;
        final build = int.tryParse(match.group(1)!) ?? 0;
        if (build <= currentBuildNumber || name.endsWith('.part')) {
          entity.deleteSync();
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _http.dispose();
    super.dispose();
  }
}
