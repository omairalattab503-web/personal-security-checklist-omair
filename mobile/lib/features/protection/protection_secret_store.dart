import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted local storage abstraction for sensitive Phase 3 data
/// (`TrustedContactConfiguration` and `IncidentSession`s).
///
/// NOTE: Never store trusted contacts or private incident notes in ordinary
/// `SharedPreferences` or logs.
abstract class ProtectionSecretStore {
  Future<String?> readTrustedContactJson();
  Future<void> writeTrustedContactJson(String json);
  Future<void> deleteTrustedContact();

  Future<String?> readIncidentSessionsJson();
  Future<void> writeIncidentSessionsJson(String json);
  Future<void> deleteIncidentSessions();
}

/// Production store backed by OS-level encrypted storage (`flutter_secure_storage`).
class FlutterProtectionSecretStore implements ProtectionSecretStore {
  FlutterProtectionSecretStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const _kTrustedContact = 'nx_p3_trusted_contact_v1';
  static const _kIncidentSessions = 'nx_p3_incident_sessions_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readTrustedContactJson() async {
    try {
      return await _storage.read(key: _kTrustedContact);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeTrustedContactJson(String json) async {
    await _storage.write(key: _kTrustedContact, value: json);
  }

  @override
  Future<void> deleteTrustedContact() async {
    await _storage.delete(key: _kTrustedContact);
  }

  @override
  Future<String?> readIncidentSessionsJson() async {
    try {
      return await _storage.read(key: _kIncidentSessions);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeIncidentSessionsJson(String json) async {
    await _storage.write(key: _kIncidentSessions, value: json);
  }

  @override
  Future<void> deleteIncidentSessions() async {
    await _storage.delete(key: _kIncidentSessions);
  }
}

/// In-memory store for automated unit & widget tests.
class InMemoryProtectionSecretStore implements ProtectionSecretStore {
  String? _contactJson;
  String? _sessionsJson;

  String? get rawContactJson => _contactJson;
  String? get rawSessionsJson => _sessionsJson;

  @override
  Future<String?> readTrustedContactJson() async => _contactJson;

  @override
  Future<void> writeTrustedContactJson(String json) async {
    _contactJson = json;
  }

  @override
  Future<void> deleteTrustedContact() async {
    _contactJson = null;
  }

  @override
  Future<String?> readIncidentSessionsJson() async => _sessionsJson;

  @override
  Future<void> writeIncidentSessionsJson(String json) async {
    _sessionsJson = json;
  }

  @override
  Future<void> deleteIncidentSessions() async {
    _sessionsJson = null;
  }
}
