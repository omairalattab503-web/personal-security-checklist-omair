import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'basirah_models.dart';

class BasirahMetadataSnapshot {
  const BasirahMetadataSnapshot({
    this.selectedModel,
    this.discoveredModels = const [],
    this.connectionVerified = false,
    this.cardEnabled = true,
    this.conversations = const [],
    this.activeConversationId,
  });

  final GeminiModelInfo? selectedModel;
  final List<GeminiModelInfo> discoveredModels;
  final bool connectionVerified;
  final bool cardEnabled;
  final List<BasirahConversation> conversations;
  final String? activeConversationId;
}

/// Non-secret metadata and conversation history store using `SharedPreferences`.
///
/// The Gemini API key is NEVER stored here — it lives exclusively in
/// `BasirahSecretStore` (`flutter_secure_storage`).
class BasirahStorage {
  static const int maxConversations = 20;
  static const int maxMessagesPerConversation = 60;

  static const _kSelectedModel = 'nx_basirah_selected_model_v1';
  static const _kDiscoveredModels = 'nx_basirah_discovered_models_v1';
  static const _kConnectionVerified = 'nx_basirah_verified_v1';
  static const _kCardEnabled = 'nx_basirah_card_enabled_v1';
  static const _kConversations = 'nx_basirah_conversations_v1';
  static const _kActiveConversationId = 'nx_basirah_active_conv_v1';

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

    final conversations = <BasirahConversation>[];
    final rawConvs = prefs.getString(_kConversations);
    if (rawConvs != null && rawConvs.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawConvs);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final conv = BasirahConversation.fromJson(item);
              if (conv.id.isNotEmpty) conversations.add(conv);
            }
          }
        }
      } catch (_) {
        // Ignore corrupted history safely.
      }
    }

    return BasirahMetadataSnapshot(
      selectedModel: selectedModel,
      discoveredModels: discovered,
      connectionVerified: prefs.getBool(_kConnectionVerified) ?? false,
      cardEnabled: prefs.getBool(_kCardEnabled) ?? true,
      conversations: conversations.take(maxConversations).toList(),
      activeConversationId: prefs.getString(_kActiveConversationId),
    );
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

  Future<void> saveConversations({
    required List<BasirahConversation> conversations,
    required String? activeConversationId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final bounded = conversations.take(maxConversations).map((c) {
      final msgs = c.messages.length > maxMessagesPerConversation
          ? c.messages.sublist(c.messages.length - maxMessagesPerConversation)
          : c.messages;
      return c.copyWith(messages: msgs).toJson();
    }).toList();
    await prefs.setString(_kConversations, jsonEncode(bounded));
    if (activeConversationId == null || activeConversationId.isEmpty) {
      await prefs.remove(_kActiveConversationId);
    } else {
      await prefs.setString(_kActiveConversationId, activeConversationId);
    }
  }
}
