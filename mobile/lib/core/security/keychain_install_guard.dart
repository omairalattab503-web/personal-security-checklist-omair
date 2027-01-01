import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_encrypted_store.dart';

/// Handles iOS Keychain persistence across app uninstall while preserving data
/// across upgrades and device restores.
///
/// Strategy:
/// - On iOS, Keychain entries survive uninstallation whereas `SharedPreferences`
///   (`NSUserDefaults`) are cleared on uninstall.
/// - On first launch without `nx_install_sentinel_v1`:
///   - If ANY legacy app key (`nx_*` or `p5_*`) exists in `SharedPreferences`,
///     this is an **upgrade or restored install** — preserve all Keychain items
///     and record the sentinel.
///   - If NO legacy app keys exist in `SharedPreferences` AND platform is iOS,
///     this is a **fresh iOS install** — delete ONLY CYBERELLE's explicitly
///     enumerated [ownedKeychainKeys] (never calling `deleteAll()` so unrelated
///     entries are never touched), then record the sentinel.
///
/// Limitation: If an iOS user reinstalls AND restores an encrypted backup
/// containing `NSUserDefaults`, the existing keys prevent clearing Keychain.
/// Conversely, an uninstall without backup clears `NSUserDefaults`, so the
/// fresh-install check safely removes orphaned CYBERELLE Keychain secrets.
class KeychainInstallGuard {
  KeychainInstallGuard({
    FlutterSecureStorage? storage,
    bool? isIosOverride,
  })  : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.unlocked_this_device,
              ),
            ),
        _isIosOverride = isIosOverride;

  static const String sentinelKey = 'nx_install_sentinel_v1';

  /// Strictly enumerated app-owned Keychain keys. Never use `deleteAll()`.
  static const List<String> ownedKeychainKeys = [
    'nx_basirah_gemini_api_key_v1',
    FlutterLocalVaultKeyStore.dekKeyName,
    'nx_p3_trusted_contact_v1',
    'nx_p3_incident_sessions_v1',
    'nx_biometric_lock_sec_v1',
  ];

  final FlutterSecureStorage _storage;
  final bool? _isIosOverride;

  bool get _isIos => _isIosOverride ?? (defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> ensureInitialized() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(sentinelKey) == true) {
      return false; // Already initialized for this install.
    }

    final hasExistingAppData = prefs.getKeys().any(
          (k) => k != sentinelKey && (k.startsWith('nx_') || k.startsWith('p5_')),
        );

    var wipedOrphanedKeys = false;
    if (_isIos && !hasExistingAppData) {
      for (final key in ownedKeychainKeys) {
        try {
          await _storage.delete(key: key);
        } catch (_) {
          // Continue clearing remaining app-owned keys safely.
        }
      }
      wipedOrphanedKeys = true;
    }

    await prefs.setBool(sentinelKey, true);
    return wipedOrphanedKeys;
  }
}
