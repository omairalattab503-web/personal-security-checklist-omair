import 'package:flutter/foundation.dart';

import '../../state/app_controller.dart';
import 'basirah_models.dart';
import 'basirah_privacy_guard.dart';
import 'basirah_secret_store.dart';
import 'basirah_storage.dart';
import 'basirah_system_prompt.dart';
import 'gemini_api_client.dart';

/// State manager for BASIRAH AI (`بصيرة`).
///
/// Orchestrates secure API key persistence, real Gemini connection testing,
/// dynamic `generateContent` model discovery, profile display-name sync, and
/// multi-turn conversation management.
class BasirahController extends ChangeNotifier {
  BasirahController({
    required this.appController,
    BasirahSecretStore? secretStore,
    BasirahStorage? storage,
    GeminiApiClient? apiClient,
  })  : _secretStore = secretStore ?? FlutterBasirahSecretStore(),
        _storage = storage ?? BasirahStorage(),
        _apiClient = apiClient ?? GeminiApiClient();

  static const int maxContextMessages = 16;

  final AppController appController;
  final BasirahSecretStore _secretStore;
  final BasirahStorage _storage;
  final GeminiApiClient _apiClient;

  bool _initialized = false;
  String? _cachedApiKey;
  bool _hasApiKey = false;
  GeminiModelInfo? _selectedModel;
  List<GeminiModelInfo> _discoveredModels = const [];
  bool _connectionVerified = false;
  bool _cardEnabled = true;
  bool _saveConversationsEnabled = true;
  BasirahConnectionState _connectionState = BasirahConnectionState.idle;
  String? _lastErrorDetail;
  bool _isSending = false;
  List<BasirahConversation> _conversations = const [];
  String? _activeConversationId;
  int _idCounter = 0;

  bool get initialized => _initialized;
  bool get hasApiKey => _hasApiKey;
  String? get apiKeyForInput => _cachedApiKey;
  GeminiModelInfo? get selectedModel => _selectedModel;
  List<GeminiModelInfo> get discoveredModels => List.unmodifiable(_discoveredModels);
  bool get connectionVerified => _connectionVerified;
  bool get cardEnabled => _cardEnabled;
  bool get saveConversationsEnabled => _saveConversationsEnabled;
  GeminiApiClient get apiClient => _apiClient;
  BasirahConnectionState get connectionState => _connectionState;
  String? get lastErrorDetail => _lastErrorDetail;
  bool get isSending => _isSending;
  List<BasirahConversation> get conversations => List.unmodifiable(_conversations);
  String? get activeConversationId => _activeConversationId;

  /// True only when a key exists, a supported model is selected, and a real
  /// connection + generation verification succeeded.
  bool get isReady => _hasApiKey && _connectionVerified && _selectedModel != null;

  /// Always reads the current user's registered display name dynamically from
  /// [AppController] so profile edits stay synchronized immediately.
  String get currentUserDisplayName => appController.displayName;

  BasirahConversation? get activeConversation {
    if (_activeConversationId == null) return null;
    for (final c in _conversations) {
      if (c.id == _activeConversationId) return c;
    }
    return null;
  }

  List<BasirahMessage> get currentMessages =>
      activeConversation?.messages ?? const [];

  String _nextId(String prefix) {
    _idCounter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  String _buildSystemPrompt() => BasirahSystemPrompt.build(
        userDisplayName: appController.displayName,
        preferArabic: appController.isAr,
      );

  Future<void> init() async {
    final storedKey = await _secretStore.readApiKey();
    final meta = await _storage.load();

    _cachedApiKey = storedKey;
    _hasApiKey = storedKey != null && storedKey.trim().isNotEmpty;
    _discoveredModels = meta.discoveredModels;
    _selectedModel = meta.selectedModel;
    _cardEnabled = meta.cardEnabled;
    _saveConversationsEnabled = meta.saveConversationsEnabled;
    _conversations = meta.conversations;
    _activeConversationId = meta.activeConversationId;

    // Never treat a missing key or missing model as verified.
    _connectionVerified =
        _hasApiKey && _selectedModel != null && meta.connectionVerified;
    _connectionState = _connectionVerified
        ? BasirahConnectionState.connected
        : BasirahConnectionState.idle;
    _lastErrorDetail = null;
    _initialized = true;
    notifyListeners();
  }

  /// Saves the API key into secure storage without pretending it is verified.
  /// If the key changed, clears previous verification & discovered models.
  Future<bool> saveApiKey(String rawKey) async {
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) {
      _connectionState = BasirahConnectionState.emptyKey;
      _lastErrorDetail = null;
      notifyListeners();
      return false;
    }

    final changed = _cachedApiKey != trimmed;
    await _secretStore.writeApiKey(trimmed);
    _cachedApiKey = trimmed;
    _hasApiKey = true;

    if (changed) {
      _connectionVerified = false;
      _discoveredModels = const [];
      _selectedModel = null;
      _connectionState = BasirahConnectionState.idle;
      _lastErrorDetail = null;
      await _storage.saveConnectionConfig(
        selectedModel: null,
        discoveredModels: const [],
        connectionVerified: false,
      );
    }

    notifyListeners();
    return true;
  }

  /// Performs a full real connection verification:
  /// 1. Validates non-empty key
  /// 2. Contacts Gemini `GET /v1beta/models`
  /// 3. Filters to models supporting `generateContent`
  /// 4. Picks the current/first supported model
  /// 5. Performs a minimal real `generateContent` test call
  ///
  /// Only marks [connectionVerified] true after receiving an actual response.
  Future<bool> testConnection({String? apiKeyOverride}) async {
    final key = (apiKeyOverride ?? _cachedApiKey ?? '').trim();
    if (key.isEmpty) {
      _connectionState = BasirahConnectionState.emptyKey;
      _connectionVerified = false;
      _lastErrorDetail = null;
      notifyListeners();
      return false;
    }

    if (apiKeyOverride != null && key != _cachedApiKey) {
      await _secretStore.writeApiKey(key);
      _cachedApiKey = key;
      _hasApiKey = true;
    }

    _lastErrorDetail = null;
    _connectionVerified = false;
    _connectionState = BasirahConnectionState.connecting;
    notifyListeners();

    try {
      _connectionState = BasirahConnectionState.verifyingKey;
      notifyListeners();

      final models = await _apiClient.listConversationalModels(key);
      if (models.isEmpty) {
        _discoveredModels = const [];
        _selectedModel = null;
        _connectionVerified = false;
        _connectionState = BasirahConnectionState.modelUnavailable;
        _lastErrorDetail = 'No conversational models supporting generateContent were returned.';
        await _storage.saveConnectionConfig(
          selectedModel: null,
          discoveredModels: const [],
          connectionVerified: false,
        );
        notifyListeners();
        return false;
      }

      _discoveredModels = models;
      final preferred = _selectedModel;
      final matched = preferred != null && models.contains(preferred)
          ? models.firstWhere((m) => m.name == preferred.name)
          : models.first;
      _selectedModel = matched;
      _connectionState = BasirahConnectionState.modelsDiscovered;
      notifyListeners();

      // Real minimal test generation request to verify the selected model works.
      await _apiClient.generateContent(
        apiKey: key,
        modelName: matched.name,
        systemInstruction: _buildSystemPrompt(),
        history: [
          BasirahMessage(
            id: 'conn_test',
            role: BasirahRole.user,
            text: appController.isAr ? 'أجب بكلمة: جاهز' : 'Reply with one word: Ready',
            timestamp: DateTime.now(),
          ),
        ],
        maxOutputTokens: 32,
        timeout: GeminiApiClient.discoveryTimeout,
      );

      _connectionVerified = true;
      _connectionState = BasirahConnectionState.connected;
      await _storage.saveConnectionConfig(
        selectedModel: _selectedModel,
        discoveredModels: _discoveredModels,
        connectionVerified: true,
      );
      notifyListeners();
      return true;
    } on GeminiApiException catch (e) {
      _connectionVerified = false;
      _connectionState = e.errorState;
      _lastErrorDetail = e.safeMessage;
      await _storage.saveConnectionConfig(
        selectedModel: _selectedModel,
        discoveredModels: _discoveredModels,
        connectionVerified: false,
      );
      notifyListeners();
      return false;
    } catch (_) {
      _connectionVerified = false;
      _connectionState = BasirahConnectionState.networkError;
      _lastErrorDetail = 'Unexpected connection error.';
      await _storage.saveConnectionConfig(
        selectedModel: _selectedModel,
        discoveredModels: _discoveredModels,
        connectionVerified: false,
      );
      notifyListeners();
      return false;
    }
  }

  /// Selects a discovered model and verifies it with a real minimal
  /// `generateContent` request so only working models remain active.
  Future<bool> selectModel(GeminiModelInfo model) async {
    if (!model.hasValidName || !model.supportsGenerateContent) {
      _connectionVerified = false;
      _connectionState = BasirahConnectionState.modelUnavailable;
      _lastErrorDetail = 'Selected model does not support generateContent.';
      notifyListeners();
      return false;
    }

    _selectedModel = model;
    _connectionVerified = false;
    _lastErrorDetail = null;

    final key = (_cachedApiKey ?? '').trim();
    if (key.isEmpty) {
      _connectionState = BasirahConnectionState.emptyKey;
      await _storage.saveConnectionConfig(
        selectedModel: model,
        discoveredModels: _discoveredModels,
        connectionVerified: false,
      );
      notifyListeners();
      return false;
    }

    _connectionState = BasirahConnectionState.verifyingKey;
    notifyListeners();

    try {
      await _apiClient.generateContent(
        apiKey: key,
        modelName: model.name,
        systemInstruction: _buildSystemPrompt(),
        history: [
          BasirahMessage(
            id: 'model_check',
            role: BasirahRole.user,
            text: appController.isAr ? 'أجب بكلمة: جاهز' : 'Reply with one word: Ready',
            timestamp: DateTime.now(),
          ),
        ],
        maxOutputTokens: 32,
        timeout: GeminiApiClient.discoveryTimeout,
      );
      _connectionVerified = true;
      _connectionState = BasirahConnectionState.connected;
      await _storage.saveConnectionConfig(
        selectedModel: model,
        discoveredModels: _discoveredModels,
        connectionVerified: true,
      );
      notifyListeners();
      return true;
    } on GeminiApiException catch (e) {
      _connectionVerified = false;
      _connectionState = e.errorState;
      _lastErrorDetail = e.safeMessage;
      await _storage.saveConnectionConfig(
        selectedModel: model,
        discoveredModels: _discoveredModels,
        connectionVerified: false,
      );
      notifyListeners();
      return false;
    }
  }

  Future<void> removeApiKey() async {
    await _secretStore.deleteApiKey();
    _cachedApiKey = null;
    _hasApiKey = false;
    _discoveredModels = const [];
    _selectedModel = null;
    _connectionVerified = false;
    _connectionState = BasirahConnectionState.idle;
    _lastErrorDetail = null;
    await _storage.saveConnectionConfig(
      selectedModel: null,
      discoveredModels: const [],
      connectionVerified: false,
    );
    notifyListeners();
  }

  Future<void> setCardEnabled(bool enabled) async {
    if (_cardEnabled == enabled) return;
    _cardEnabled = enabled;
    notifyListeners();
    await _storage.saveCardEnabled(enabled);
  }

  Future<void> setSaveConversationsEnabled(bool enabled) async {
    if (_saveConversationsEnabled == enabled) return;
    _saveConversationsEnabled = enabled;
    if (!enabled) {
      _conversations = const [];
      _activeConversationId = null;
    }
    notifyListeners();
    await _storage.saveSaveConversationsEnabled(enabled);
  }

  Future<void> startNewConversation() async {
    _activeConversationId = null;
    notifyListeners();
    await _persistConversations();
  }

  Future<void> selectConversation(String conversationId) async {
    if (!_conversations.any((c) => c.id == conversationId)) return;
    _activeConversationId = conversationId;
    notifyListeners();
    await _persistConversations();
  }

  Future<void> deleteConversation(String conversationId) async {
    _conversations = _conversations.where((c) => c.id != conversationId).toList();
    if (_activeConversationId == conversationId) {
      _activeConversationId = _conversations.isNotEmpty ? _conversations.first.id : null;
    }
    notifyListeners();
    await _persistConversations();
  }

  Future<void> clearCurrentConversation() async {
    final current = activeConversation;
    if (current == null) return;
    await deleteConversation(current.id);
  }

  Future<void> clearAllConversations() async {
    _conversations = const [];
    _activeConversationId = null;
    notifyListeners();
    await _persistConversations();
  }

  String _scrubOutgoingMessage(String rawText) {
    var text = BasirahPrivacyGuard.clampLength(
      rawText,
      BasirahPrivacyGuard.maxMessageChars,
    );
    final key = (_cachedApiKey ?? '').trim();
    if (key.isNotEmpty && text.contains(key)) {
      text = text.replaceAll(key, '[REDACTED_API_KEY]');
    }
    return text;
  }

  Future<void> sendMessage(String rawText) async {
    final text = _scrubOutgoingMessage(rawText);
    if (text.isEmpty || _isSending || !isReady) return;

    final now = DateTime.now();
    final userMsg = BasirahMessage(
      id: _nextId('u'),
      role: BasirahRole.user,
      text: text,
      timestamp: now,
    );

    final conv = _upsertActiveConversation(userMsg, now);
    _isSending = true;
    notifyListeners();
    await _persistConversations();

    await _generateAndAppend(conv.id);
  }

  Future<void> regenerateLastResponse() async {
    if (_isSending || !isReady) return;
    final conv = activeConversation;
    if (conv == null || conv.messages.isEmpty) return;

    final msgs = List<BasirahMessage>.from(conv.messages);
    while (msgs.isNotEmpty && (msgs.last.role == BasirahRole.model || msgs.last.isError)) {
      msgs.removeLast();
    }
    if (msgs.isEmpty) return;

    _replaceConversationMessages(conv.id, msgs);
    _isSending = true;
    notifyListeners();
    await _persistConversations();

    await _generateAndAppend(conv.id);
  }

  Future<void> retryLastFailedMessage() async {
    await regenerateLastResponse();
  }

  Future<void> _generateAndAppend(String convId) async {
    final conv = _conversations.firstWhere((c) => c.id == convId);
    final key = (_cachedApiKey ?? '').trim();
    final model = _selectedModel;

    if (key.isEmpty || model == null) {
      _isSending = false;
      _connectionVerified = false;
      _connectionState = key.isEmpty
          ? BasirahConnectionState.emptyKey
          : BasirahConnectionState.modelUnavailable;
      notifyListeners();
      return;
    }

    final window = conv.messages
        .where((m) => !m.isError)
        .toList();
    final contextSlice = window.length > maxContextMessages
        ? window.sublist(window.length - maxContextMessages)
        : window;

    try {
      final reply = await _apiClient.generateContent(
        apiKey: key,
        modelName: model.name,
        systemInstruction: _buildSystemPrompt(),
        history: contextSlice,
      );
      final assistantMsg = BasirahMessage(
        id: _nextId('a'),
        role: BasirahRole.model,
        text: reply,
        timestamp: DateTime.now(),
      );
      _appendToConversation(convId, assistantMsg);
      _connectionState = BasirahConnectionState.connected;
      _lastErrorDetail = null;
    } on GeminiApiException catch (e) {
      final errorMsg = BasirahMessage(
        id: _nextId('e'),
        role: BasirahRole.model,
        text: e.safeMessage,
        timestamp: DateTime.now(),
        isError: true,
        errorState: e.errorState,
      );
      _appendToConversation(convId, errorMsg);
      _lastErrorDetail = e.safeMessage;
      if (e.errorState == BasirahConnectionState.invalidApiKey ||
          e.errorState == BasirahConnectionState.modelUnavailable) {
        _connectionVerified = false;
        _connectionState = e.errorState;
        await _storage.saveConnectionConfig(
          selectedModel: _selectedModel,
          discoveredModels: _discoveredModels,
          connectionVerified: false,
        );
      }
    } catch (_) {
      final errorMsg = BasirahMessage(
        id: _nextId('e'),
        role: BasirahRole.model,
        text: 'Unexpected error while generating response.',
        timestamp: DateTime.now(),
        isError: true,
        errorState: BasirahConnectionState.networkError,
      );
      _appendToConversation(convId, errorMsg);
    } finally {
      _isSending = false;
      notifyListeners();
      await _persistConversations();
    }
  }

  BasirahConversation _upsertActiveConversation(BasirahMessage firstMsg, DateTime now) {
    final existing = activeConversation;
    if (existing != null) {
      final updated = existing.copyWith(
        updatedAt: now,
        messages: [...existing.messages, firstMsg],
      );
      _conversations = [
        updated,
        for (final c in _conversations)
          if (c.id != updated.id) c,
      ];
      return updated;
    }

    final cleanTitle = firstMsg.text.length > 38
        ? '${firstMsg.text.substring(0, 38)}…'
        : firstMsg.text;
    final created = BasirahConversation(
      id: _nextId('conv'),
      title: cleanTitle,
      createdAt: now,
      updatedAt: now,
      messages: [firstMsg],
    );
    _activeConversationId = created.id;
    _conversations = [created, ..._conversations].take(BasirahStorage.maxConversations).toList();
    return created;
  }

  void _appendToConversation(String convId, BasirahMessage msg) {
    final now = DateTime.now();
    final updatedList = <BasirahConversation>[];
    for (final c in _conversations) {
      if (c.id == convId) {
        final msgs = [...c.messages, msg];
        updatedList.add(c.copyWith(
          updatedAt: now,
          messages: msgs.length > BasirahStorage.maxMessagesPerConversation
              ? msgs.sublist(msgs.length - BasirahStorage.maxMessagesPerConversation)
              : msgs,
        ));
      } else {
        updatedList.add(c);
      }
    }
    _conversations = updatedList;
  }

  void _replaceConversationMessages(String convId, List<BasirahMessage> messages) {
    final now = DateTime.now();
    _conversations = [
      for (final c in _conversations)
        if (c.id == convId) c.copyWith(updatedAt: now, messages: messages) else c,
    ];
  }

  Future<void> _persistConversations() async {
    if (!_saveConversationsEnabled) return;
    try {
      await _storage.saveConversations(
        conversations: _conversations,
        activeConversationId: _activeConversationId,
      );
    } catch (_) {
      // Fail closed without writing plaintext or crashing the active chat turn.
    }
  }

  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }
}
