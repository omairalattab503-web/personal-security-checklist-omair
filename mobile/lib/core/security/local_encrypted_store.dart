import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Exception thrown when the encrypted local vault cannot protect or verify
/// a sensitive record. Callers MUST fail closed and never fall back to
/// plaintext persistence.
class LocalVaultException implements Exception {
  const LocalVaultException(this.message);
  final String message;

  @override
  String toString() => 'LocalVaultException: $message';
}

/// OS-backed storage abstraction holding the 256-bit Data Encryption Key (DEK)
/// used for authenticated local encryption of potentially large BASIRAH
/// conversation and analysis records.
abstract class LocalVaultKeyStore {
  Future<String?> readDekBase64();
  Future<void> writeDekBase64(String dekBase64);
  Future<void> deleteDek();
}

/// Production DEK store backed by Android Keystore / EncryptedSharedPreferences
/// and iOS Keychain (`unlocked_this_device`).
class FlutterLocalVaultKeyStore implements LocalVaultKeyStore {
  FlutterLocalVaultKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.unlocked_this_device,
              ),
            );

  static const String dekKeyName = 'nx_basirah_local_dek_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readDekBase64() async {
    final value = await _storage.read(key: dekKeyName);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  @override
  Future<void> writeDekBase64(String dekBase64) async {
    await _storage.write(key: dekKeyName, value: dekBase64.trim());
  }

  @override
  Future<void> deleteDek() async {
    await _storage.delete(key: dekKeyName);
  }
}

/// In-memory DEK store strictly for automated tests.
class InMemoryLocalVaultKeyStore implements LocalVaultKeyStore {
  InMemoryLocalVaultKeyStore([this._dek]);
  String? _dek;

  String? get rawDek => _dek;

  @override
  Future<String?> readDekBase64() async => _dek;

  @override
  Future<void> writeDekBase64(String dekBase64) async {
    _dek = dekBase64.trim();
  }

  @override
  Future<void> deleteDek() async {
    _dek = null;
  }
}

/// Authenticated local encryption envelope helper using AES-256-GCM with:
/// - OS-backed 256-bit DEK stored exclusively in [LocalVaultKeyStore].
/// - Fresh 96-bit CSPRNG nonce (`Random.secure()`) per write.
/// - 128-bit GCM authentication tag (MAC).
/// - Domain-separated AAD (`cyberelle:v2:<recordKey>`) preventing ciphertext
///   swapping across storage keys.
class LocalEncryptedStore {
  LocalEncryptedStore({
    LocalVaultKeyStore? keyStore,
    AesGcm? cipher,
  })  : _keyStore = keyStore ?? FlutterLocalVaultKeyStore(),
        _cipher = cipher ?? AesGcm.with256bits();

  static const int envelopeVersion = 2;
  static const int _dekByteLength = 32;
  static const int _nonceByteLength = 12;
  static const int _macByteLength = 16;

  final LocalVaultKeyStore _keyStore;
  final AesGcm _cipher;
  final Random _random = Random.secure();

  Future<SecretKey> _getOrCreateKey({required bool createIfMissing}) async {
    try {
      final raw = await _keyStore.readDekBase64();
      if (raw != null && raw.isNotEmpty) {
        final bytes = base64Decode(raw);
        if (bytes.length != _dekByteLength) {
          throw const LocalVaultException('Stored DEK has unexpected length.');
        }
        return SecretKey(bytes);
      }
      if (!createIfMissing) {
        throw const LocalVaultException('Missing vault encryption key.');
      }
      final newKeyBytes = List<int>.generate(
        _dekByteLength,
        (_) => _random.nextInt(256),
      );
      await _keyStore.writeDekBase64(base64Encode(newKeyBytes));
      return SecretKey(newKeyBytes);
    } on LocalVaultException {
      rethrow;
    } catch (_) {
      throw const LocalVaultException('Unable to access OS-backed key store.');
    }
  }

  List<int> _aadFor(String recordKey) => utf8.encode('cyberelle:v2:$recordKey');

  /// Encrypts [plaintext] into a versioned JSON AES-256-GCM envelope.
  Future<String> encryptString({
    required String recordKey,
    required String plaintext,
  }) async {
    final key = await _getOrCreateKey(createIfMissing: true);
    final nonce = List<int>.generate(
      _nonceByteLength,
      (_) => _random.nextInt(256),
    );
    final box = await _cipher.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
      aad: _aadFor(recordKey),
    );
    return jsonEncode(<String, dynamic>{
      'v': envelopeVersion,
      'alg': 'AES-256-GCM',
      'iv': base64Encode(box.nonce),
      'ct': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  /// Decrypts and authenticates an AES-256-GCM envelope for [recordKey].
  /// Throws [LocalVaultException] on tampering, wrong key, wrong AAD, or
  /// malformed envelope.
  Future<String> decryptString({
    required String recordKey,
    required String envelopeJson,
  }) async {
    final key = await _getOrCreateKey(createIfMissing: false);
    final dynamic decoded;
    try {
      decoded = jsonDecode(envelopeJson);
    } catch (_) {
      throw const LocalVaultException('Encrypted envelope is not valid JSON.');
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['v'] != envelopeVersion ||
        decoded['alg'] != 'AES-256-GCM') {
      throw const LocalVaultException('Unsupported encrypted envelope format.');
    }

    final ivRaw = decoded['iv'];
    final ctRaw = decoded['ct'];
    final macRaw = decoded['mac'];
    if (ivRaw is! String || ctRaw is! String || macRaw is! String) {
      throw const LocalVaultException('Encrypted envelope is missing fields.');
    }

    final List<int> iv;
    final List<int> ct;
    final List<int> mac;
    try {
      iv = base64Decode(ivRaw);
      ct = base64Decode(ctRaw);
      mac = base64Decode(macRaw);
    } catch (_) {
      throw const LocalVaultException('Encrypted envelope has invalid base64.');
    }

    if (iv.length != _nonceByteLength || mac.length != _macByteLength) {
      throw const LocalVaultException('Encrypted envelope has invalid lengths.');
    }

    try {
      final clear = await _cipher.decrypt(
        SecretBox(ct, nonce: iv, mac: Mac(mac)),
        secretKey: key,
        aad: _aadFor(recordKey),
      );
      return utf8.decode(clear);
    } on SecretBoxAuthenticationError {
      throw const LocalVaultException('Encrypted record authentication failed.');
    } catch (_) {
      throw const LocalVaultException('Unable to decrypt local record.');
    }
  }
}
