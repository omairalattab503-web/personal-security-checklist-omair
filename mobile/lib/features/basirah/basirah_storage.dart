import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/security/local_encrypted_store.dart';
import 'basirah_models.dart';

class BasirahMetadataSnapshot {
  const BasirahMetadataSnapshot({
    this.selectedModel,
    this.discoveredModels = const [],
    this.connectionVerified = false,
    this.cardEnabled = true,
    this.saveConversationsEnabled = true,
    this.conversations = const [],
    this.activeConversationId,
    this.migrationSucceeded = false,
    this.encryptionUnavailable = false,
  });

  final GeminiModelInfo? selectedModel;
  final List<GeminiModelInfo> discoveredModels;
  final bool connectionVerified;
  final bool cardEnabled;
  final bool saveConversationsEnabled;
  final List<BasirahConversation> conversations;
  final String? activeConversationId;
  final bool migrationSucceeded;
  final bool encryptionUnavailable;
}

/// Encrypted local persistence for BASIRAH AI conversations + non-secret model
/// metadata.
///
/// Security architecture (Phase 00.1 — F-04):
/// - The Gemini API key is NEVER stored here (lives in `BasirahSecretStore`).
/// - Conversations and active conversation ID are encrypted locally using
///   AES-256-GCM ([LocalEncryptedStore]) with an OS-backed 256-bit DEK stored
///   in `FlutterSecureStorage`.
/// - Plaintext legacy keys (`nx_basirah_conversations_v1`,
///   `nx_basirah_active_conv_v1`) are NEVER written.
/// - On load, an idempotent 5-step migration upgrades legacy plaintext records:
///   1. Read & validate legacy records.
///   2. Reuse verified v2 ciphertext if an earlier migration was interrupted.
///   3. Encrypt and write `nx_basirah_conversations_enc_v2`.
///   4. Immediately read back, decrypt, and verify IDs & counts match.
///   5. Remove legacy plaintext keys ONLY after verification succeeds.
class BasirahStorage {
  BasirahStorage({LocalEncryptedStore? encryptedStore})
      : _encryptedStore = encryptedStore ?? LocalEncryptedStore();

  static const int maxConversations = 20;
  static const int maxMessagesPerConversation = 60;

  // Non-sensitive metadata keys
  static const _kSelectedModel = 'nx_basirah_selected_model_v1';
  static const _kDiscoveredModels = 'nx_basirah_discovered_models_v1';
  static const _kConnectionVerified = 'nx_basirah_verified_v1';
  static const _kCardEnabled = 'nx_basirah_card_enabled_v1';
  static const _kSaveConversations = 'nx_basirah_save_convs_v1';

  // Encrypted conversation record key (v2)
  static const encryptedConversationsKey = 'nx_basirah_conversations_enc_v2';

  // Legacy plaintext keys (read-only for verified migration; never written)
  static const legacyConversationsKey = 'nx_basirah_conversations_v1';
  static const legacyActiveConversationKey = 'nx_basirah_active_conv_v1';

  final LocalEncryptedStore _encryptedStore;

  Future<BasirahMetadataSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();

    GeminiModelInfo? selectedModel;
    final rawSelected = prefs.getString(_kSelectedModel);
    if (rawSelected != null && rawSelected.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSelected);
        if (decoded is Map<String, dynamic>) {
          final parsed = GeminiModelInfo.fromJson(decoded);
          if (parsed.hasValidName && parsed.supportsGenerateContent) {
            selectedModel = parsed;
          }
        }
      } catch (_) {
        selectedModel = null;
      }
    }

    final discovered = <GeminiModelInfo>[];
    final rawDiscovered = prefs.getString(_kDiscoveredModels);
    if (rawDiscovered != null && rawDiscovered.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDiscovered);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final model = GeminiModelInfo.fromJson(item);
              if (model.hasValidName && model.supportsGenerateContent) {
                discovered.add(model);
              }
            }
          }
        }
      } catch (_) {
        // Ignore corrupted cache safely.
      }
    }

    final saveEnabled = prefs.getBool(_kSaveConversations) ?? true;
    var conversations = <BasirahConversation>[];
    String? activeId;
    var migrated = false;
    var encryptionUnavailable = false;

    final rawEnc = prefs.getString(encryptedConversationsKey);
    final rawLegacy = prefs.getString(legacyConversationsKey);
    final rawLegacyActive = prefs.getString(legacyActiveConversationKey);

    // Try reading existing v2 encrypted record first.
    var hasValidEncrypted = false;
    if (rawEnc != null && rawEnc.isNotEmpty) {
      try {
        final decrypted = await _encryptedStore.decryptString(
          recordKey: encryptedConversationsKey,
          envelopeJson: rawEnc,
        );
        final parsed = _parseConversationPayload(decrypted);
        if (parsed != null) {
          conversations = parsed.$1;
          activeId = parsed.$2;
          hasValidEncrypted = true;
        }
      } on LocalVaultException {
        encryptionUnavailable = true;
      }
    }

    // Handle interrupted migration or fresh legacy-to-encrypted upgrade.
    if (rawLegacy != null && rawLegacy.isNotEmpty) {
      final legacyParsed = _parseLegacyConversations(rawLegacy, rawLegacyActive);
      if (hasValidEncrypted) {
        // Step 5 cleanup: previous migration wrote v2 safely before process died.
        await prefs.remove(legacyConversationsKey);
        await prefs.remove(legacyActiveConversationKey);
        migrated = true;
      } else if (legacyParsed != null) {
        if (!saveEnabled) {
          await prefs.remove(legacyConversationsKey);
          await prefs.remove(legacyActiveConversationKey);
        } else {
          final ok = await _migrateLegacyConversations(
            prefs: prefs,
            conversations: legacyParsed.$1,
            activeId: legacyParsed.$2,
          );
          if (ok) {
            conversations = legacyParsed.$1;
            activeId = legacyParsed.$2;
            migrated = true;
            encryptionUnavailable = false;
          } else {
            // Keep legacy intact on storage failure; expose in memory without
            // silently discarding user history.
            conversations = legacyParsed.$1;
            activeId = legacyParsed.$2;
            encryptionUnavailable = true;
          }
        }
      } else {
        // Legacy blob is unparseable/corrupt JSON — drop safely without crash.
        await prefs.remove(legacyConversationsKey);
        await prefs.remove(legacyActiveConversationKey);
      }
    } else if (rawLegacyActive != null) {
      await prefs.remove(legacyActiveConversationKey);
    }

    if (!saveEnabled) {
      conversations = const [];
      activeId = null;
    }

    return BasirahMetadataSnapshot(
      selectedModel: selectedModel,
      discoveredModels: discovered,
      connectionVerified: prefs.getBool(_kConnectionVerified) ?? false,
      cardEnabled: prefs.getBool(_kCardEnabled) ?? true,
      saveConversationsEnabled: saveEnabled,
      conversations: conversations.take(maxConversations).toList(),
      activeConversationId: activeId,
      migrationSucceeded: migrated,
      encryptionUnavailable: encryptionUnavailable,
    );
  }

  Future<bool> _migrateLegacyConversations({
    required SharedPreferences prefs,
    required List<BasirahConversation> conversations,
    required String? activeId,
  }) async {
    try {
      final bounded = _boundConversations(conversations);
      final encoded = jsonEncode(<String, dynamic>{
        'v': 2,
        'activeConversationId': activeId,
        'conversations': [for (final c in bounded) c.toJson()],
      });

      // Step 3: Encrypt & write v2 record.
      final envelope = await _encryptedStore.encryptString(
        recordKey: encryptedConversationsKey,
        plaintext: encoded,
      );
      await prefs.setString(encryptedConversationsKey, envelope);

      // Step 4: Read back, decrypt, and verify exact conversation IDs.
      final readBack = prefs.getString(encryptedConversationsKey);
      if (readBack == null || readBack.isEmpty) return false;
      final decrypted = await _encryptedStore.decryptString(
        recordKey: encryptedConversationsKey,
        envelopeJson: readBack,
      );
      final verified = _parseConversationPayload(decrypted);
      if (verified == null) return false;
      final expectedIds = [for (final c in bounded) c.id];
      final actualIds = [for (final c in verified.$1) c.id];
      if (expectedIds.length != actualIds.length) return false;
      for (var i = 0; i < expectedIds.length; i++) {
        if (expectedIds[i] != actualIds[i]) return false;
      }

      // Step 5: Delete legacy plaintext ONLY after verified read-back.
      await prefs.remove(legacyConversationsKey);
      await prefs.remove(legacyActiveConversationKey);
      return true;
    } catch (_) {
      return false;
    }
  }

  (List<BasirahConversation>, String?)? _parseConversationPayload(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final rawList = decoded['conversations'];
      if (rawList is! List) return null;
      final conversations = <BasirahConversation>[];
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final conv = BasirahConversation.fromJson(item);
          if (conv.id.isNotEmpty) conversations.add(conv);
        }
      }
      final activeRaw = decoded['activeConversationId'];
      final activeId = activeRaw is String && activeRaw.isNotEmpty ? activeRaw : null;
      return (_boundConversations(conversations), activeId);
    } catch (_) {
      return null;
    }
  }

  (List<BasirahConversation>, String?)? _parseLegacyConversations(
    String rawLegacy,
    String? rawLegacyActive,
  ) {
    try {
      final decoded = jsonDecode(rawLegacy);
      if (decoded is! List) return null;
      final conversations = <BasirahConversation>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final conv = BasirahConversation.fromJson(item);
          if (conv.id.isNotEmpty) conversations.add(conv);
        }
      }
      final activeId = rawLegacyActive != null && rawLegacyActive.isNotEmpty
          ? rawLegacyActive
          : null;
      return (_boundConversations(conversations), activeId);
    } catch (_) {
      return null;
    }
  }

  List<BasirahConversation> _boundConversations(
    List<BasirahConversation> conversations,
  ) {
    return conversations.take(maxConversations).map((c) {
      final msgs = c.messages.length > maxMessagesPerConversation
          ? c.messages.sublist(c.messages.length - maxMessagesPerConversation)
          : c.messages;
      return c.copyWith(messages: msgs);
    }).toList();
  }

  Future<void> saveConnectionConfig({
    required GeminiModelInfo? selectedModel,
    required List<GeminiModelInfo> discoveredModels,
    required bool connectionVerified,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (selectedModel == null) {
      await prefs.remove(_kSelectedModel);
    } else {
      await prefs.setString(_kSelectedModel, jsonEncode(selectedModel.toJson()));
    }
    await prefs.setString(
      _kDiscoveredModels,
      jsonEncode([for (final m in discoveredModels) m.toJson()]),
    );
    await prefs.setBool(_kConnectionVerified, connectionVerified);
  }

  Future<void> saveCardEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kCardEnabled, enabled);
  }

  Future<void> saveSaveConversationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSaveConversations, enabled);
    if (!enabled) {
      await clearConversations();
    }
  }

  Future<void> saveConversations({
    required List<BasirahConversation> conversations,
    required String? activeConversationId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final saveEnabled = prefs.getBool(_kSaveConversations) ?? true;
    if (!saveEnabled) {
      await clearConversations();
      return;
    }

    final bounded = _boundConversations(conversations);
    if (bounded.isEmpty) {
      await clearConversations();
      return;
    }

    final encoded = jsonEncode(<String, dynamic>{
      'v': 2,
      'activeConversationId': activeConversationId,
      'conversations': [for (final c in bounded) c.toJson()],
    });

    // Fail closed: NEVER fall back to plaintext SharedPreferences.
    final envelope = await _encryptedStore.encryptString(
      recordKey: encryptedConversationsKey,
      plaintext: encoded,
    );
    await prefs.setString(encryptedConversationsKey, envelope);
    await prefs.remove(legacyConversationsKey);
    await prefs.remove(legacyActiveConversationKey);
  }

  Future<void> clearConversations() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(encryptedConversationsKey);
    await prefs.remove(legacyConversationsKey);
    await prefs.remove(legacyActiveConversationKey);
  }
}
