import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/update_manifest.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/services/update_service.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const validSha = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const baseUrl =
      'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/download/mobile-v1.0.5';

  Map<String, dynamic> validJson() => {
        'schemaVersion': 1,
        'app': 'nexaryx-security',
        'version': '1.0.5',
        'buildNumber': 105,
        'tag': 'mobile-v1.0.5',
        'releaseUrl':
            'https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/tag/mobile-v1.0.5',
        'apks': {
          'arm64-v8a': {
            'url': '$baseUrl/NEXARYX-Security-arm64-v8a.apk',
            'sha256': validSha,
            'size': 19000000,
          },
          'universal': {
            'url': '$baseUrl/NEXARYX-Security-universal.apk',
            'sha256': validSha,
            'size': 49000000,
          },
        },
        'content': {
          'url': '$baseUrl/nexaryx_bundle.json',
          'sha256': validSha,
          'size': 300000,
        },
      };

  test('UpdateManifest.tryParse accepts valid signed manifest and picks optimal ABI', () {
    final manifest = UpdateManifest.tryParse(validJson());
    expect(manifest, isNotNull);
    expect(manifest!.version, '1.0.5');
    expect(manifest.buildNumber, 105);

    expect(
      manifest.selectApk(const ['arm64-v8a', 'armeabi-v7a'])?.url,
      contains('arm64-v8a'),
    );
    expect(
      manifest.selectApk(const ['x86_64'])?.url,
      contains('universal'),
    );
  });

  test('UpdateManifest.tryParse rejects untrusted origins and invalid hashes', () {
    final evil = validJson();
    (evil['apks'] as Map)['arm64-v8a']['url'] = 'https://evil.example/app.apk';
    (evil['apks'] as Map)['universal']['url'] = 'https://evil.example/all.apk';
    evil['content'] = null;
    expect(UpdateManifest.tryParse(evil), isNull);

    final wrongApp = validJson()..['app'] = 'other-app';
    expect(UpdateManifest.tryParse(wrongApp), isNull);

    final badReleaseUrl = validJson()..['releaseUrl'] = 'https://evil.example/releases';
    expect(UpdateManifest.tryParse(badReleaseUrl), isNull);
  });

  test('verifySha256Bytes validates intact payloads and rejects tampered data', () {
    final payload = utf8.encode('nexaryx-integrity-check');
    final expected = sha256.convert(payload).toString();
    expect(verifySha256Bytes(payload, expected), isTrue);
    expect(verifySha256Bytes(payload, expected.toUpperCase()), isTrue);
    expect(verifySha256Bytes(utf8.encode('tampered'), expected), isFalse);
  });

  test('AppController hot-swaps updated bundle while preserving user progress and bookmarks', () async {
    SharedPreferences.setMockInitialValues({});
    final raw = File('assets/data/nexaryx_bundle.json').readAsStringSync();
    final bundle = NexaryxBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final repo = ProgressRepository();
    final controller = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
    );

    final firstItemId = bundle.sections.first.checklist.first.id;
    await controller.toggleCompleted(firstItemId);
    await controller.toggleItemBookmark(firstItemId);
    expect(controller.autoUpdateEnabled, isTrue);

    controller.applyUpdatedBundle(bundle);
    expect(controller.isCompleted(firstItemId), isTrue);
    expect(controller.isItemBookmarked(firstItemId), isTrue);

    await controller.setAutoUpdateEnabled(false);
    expect(controller.autoUpdateEnabled, isFalse);
  });
}
