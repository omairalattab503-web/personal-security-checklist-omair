import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for secure local persistence of the user-provided Gemini API key.
///
/// NOTE: On a mobile device, even OS-backed secure storage (Android Keystore /
/// iOS Keychain) protects data at rest from casual access and other apps, but
/// cannot make a client-side key impossible to extract on a rooted/compromised
/// device. Never store API keys in ordinary `SharedPreferences`.
abstract class BasirahSecretStore {
  Future<String?> readApiKey();
  Future<void> writeApiKey(String apiKey);
  Future<void> deleteApiKey();
}

/// Production secret store backed by `flutter_secure_storage`.
class FlutterBasirahSecretStore implements BasirahSecretStore {
  FlutterBasirahSecretStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const _kApiKey = 'nx_basirah_gemini_api_key_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readApiKey() async {
    try {
      final value = await _storage.read(key: _kApiKey);
      if (value == null || value.trim().isEmpty) return null;
      return value.trim();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeApiKey(String apiKey) async {
    await _storage.write(key: _kApiKey, value: apiKey.trim());
  }

  @override
  Future<void> deleteApiKey() async {
    await _storage.delete(key: _kApiKey);
  }
}

/// In-memory secret store for automated unit and widget tests.
class InMemoryBasirahSecretStore implements BasirahSecretStore {
  InMemoryBasirahSecretStore([this._value]);

  String? _value;

  @override
  Future<String?> readApiKey() async => _value;

  @override
  Future<void> writeApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    _value = trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> deleteApiKey() async {
    _value = null;
  }
}
