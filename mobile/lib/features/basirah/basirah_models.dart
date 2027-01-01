/// Strongly typed models for BASIRAH AI and Google Gemini REST responses.
class GeminiModelInfo {
  const GeminiModelInfo({
    required this.name,
    required this.displayName,
    this.description = '',
    this.supportedGenerationMethods = const [],
    this.inputTokenLimit,
    this.outputTokenLimit,
  });

  /// Canonical resource name, e.g. `models/gemini-2.5-flash`.
  final String name;

  /// Human-readable name returned by Gemini API.
  final String displayName;

  /// Optional model description returned by Gemini API.
  final String description;

  /// Methods reported by `supportedGenerationMethods`.
  final List<String> supportedGenerationMethods;

  final int? inputTokenLimit;
  final int? outputTokenLimit;

  /// Short identifier without the leading `models/` prefix.
  String get shortId => name.startsWith('models/') ? name.substring(7) : name;

  /// Whether the model explicitly advertises `generateContent`.
  bool get supportsGenerateContent =>
      supportedGenerationMethods.contains('generateContent');

  /// Whether the model explicitly advertises `streamGenerateContent`.
  bool get supportsStreaming =>
      supportedGenerationMethods.contains('streamGenerateContent');

  /// Structured JSON output support requires `generateContent`.
  bool get supportsStructuredOutput => supportsGenerateContent;

  /// Conservative dynamic capability check for multimodal image input using
  /// discovered metadata only (no hardcoded deprecated model IDs).
  bool get supportsImageInput {
    if (!supportsGenerateContent) return false;
    final meta = '${name.toLowerCase()} ${displayName.toLowerCase()} ${description.toLowerCase()}';
    const textOnlyMarkers = [
      'embedding',
      'aqa',
      'imagen',
      'veo',
      'tts',
      'whisper',
      'text-only',
      'text only',
      'gemma-3-1b',
      'gemma-2',
    ];
    for (final marker in textOnlyMarkers) {
      if (meta.contains(marker)) return false;
    }
    return meta.contains('vision') ||
        meta.contains('multimodal') ||
        meta.contains('image') ||
        name.toLowerCase().contains('gemini');
  }

  /// Validates resource name format before interpolating into a request path.
  static final RegExp validModelNamePattern =
      RegExp(r'^models/[A-Za-z0-9._-]+$');

  bool get hasValidName => validModelNamePattern.hasMatch(name);

  factory GeminiModelInfo.fromJson(Map<String, dynamic> json) {
    final rawName = (json['name'] ?? '').toString().trim();
    final rawDisplay = (json['displayName'] ?? '').toString().trim();
    final rawMethods = json['supportedGenerationMethods'];
    final methods = <String>[
      if (rawMethods is List)
        for (final m in rawMethods)
          if (m is String && m.trim().isNotEmpty) m.trim(),
    ];
    final normalizedName =
        rawName.startsWith('models/') || rawName.isEmpty ? rawName : 'models/$rawName';
    return GeminiModelInfo(
      name: normalizedName,
      displayName: rawDisplay.isNotEmpty
          ? rawDisplay
          : (normalizedName.startsWith('models/')
              ? normalizedName.substring(7)
              : normalizedName),
      description: (json['description'] ?? '').toString().trim(),
      supportedGenerationMethods: List.unmodifiable(methods),
      inputTokenLimit: json['inputTokenLimit'] is int ? json['inputTokenLimit'] as int : null,
      outputTokenLimit: json['outputTokenLimit'] is int ? json['outputTokenLimit'] as int : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'displayName': displayName,
        'description': description,
        'supportedGenerationMethods': supportedGenerationMethods,
        if (inputTokenLimit != null) 'inputTokenLimit': inputTokenLimit,
        if (outputTokenLimit != null) 'outputTokenLimit': outputTokenLimit,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeminiModelInfo && runtimeType == other.runtimeType && name == other.name;

  @override
  int get hashCode => name.hashCode;
}

enum BasirahConnectionState {
  idle,
  connecting,
  verifyingKey,
  modelsDiscovered,
  connected,
  emptyKey,
  invalidApiKey,
  networkError,
  modelUnavailable,
  rateLimited,
  quotaExceeded,
  blockedResponse;

  bool get isBusy =>
      this == connecting || this == verifyingKey || this == modelsDiscovered;

  bool get isError =>
      this == emptyKey ||
      this == invalidApiKey ||
      this == networkError ||
      this == modelUnavailable ||
      this == rateLimited ||
      this == quotaExceeded ||
      this == blockedResponse;
}

enum BasirahRole {
  user,
  model;

  static BasirahRole fromWire(String? raw) =>
      raw == 'model' ? BasirahRole.model : BasirahRole.user;
}

class BasirahMessage {
  const BasirahMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.isError = false,
    this.errorState,
  });

  final String id;
  final BasirahRole role;
  final String text;
  final DateTime timestamp;
  final bool isError;
  final BasirahConnectionState? errorState;

  factory BasirahMessage.fromJson(Map<String, dynamic> json) {
    final errName = json['errorState']?.toString();
    BasirahConnectionState? parsedError;
    if (errName != null && errName.isNotEmpty) {
      for (final s in BasirahConnectionState.values) {
        if (s.name == errName) {
          parsedError = s;
          break;
        }
      }
    }
    return BasirahMessage(
      id: (json['id'] ?? '').toString(),
      role: BasirahRole.fromWire(json['role']?.toString()),
      text: (json['text'] ?? '').toString(),
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isError: json['isError'] == true,
      errorState: parsedError,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        if (isError) 'isError': true,
        if (errorState != null) 'errorState': errorState!.name,
      };
}

class BasirahConversation {
  const BasirahConversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<BasirahMessage> messages;

  BasirahConversation copyWith({
    String? title,
    DateTime? updatedAt,
    List<BasirahMessage>? messages,
  }) {
    return BasirahConversation(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  factory BasirahConversation.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'];
    final messages = <BasirahMessage>[
      if (rawMsgs is List)
        for (final entry in rawMsgs)
          if (entry is Map<String, dynamic>) BasirahMessage.fromJson(entry),
    ];
    final created = DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return BasirahConversation(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      createdAt: created,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? created,
      messages: messages,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': [for (final m in messages) m.toJson()],
      };
}
