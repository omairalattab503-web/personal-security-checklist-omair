import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'basirah_analysis_models.dart';
import 'basirah_analysis_repository.dart';
import 'basirah_controller.dart';
import 'basirah_models.dart';
import 'basirah_privacy_guard.dart';
import 'gemini_api_client.dart';
import 'link_analysis_service.dart';
import 'message_analysis_service.dart';
import 'situation_analysis_service.dart';

class PickedScreenshot {
  const PickedScreenshot({
    required this.bytes,
    required this.mimeType,
    required this.name,
  });

  final Uint8List bytes;
  final String mimeType;
  final String name;
}

/// Injectable picker abstraction so tests never rely on platform channels.
abstract class ScreenshotPicker {
  Future<PickedScreenshot?> pickFromGallery();
}

class DeviceScreenshotPicker implements ScreenshotPicker {
  DeviceScreenshotPicker({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Returns `true` ONLY when [path] resides inside an app-owned temporary /
  /// cache directory, guaranteeing original user gallery photos are NEVER
  /// deleted.
  @visibleForTesting
  static bool isAppOwnedTempPath(String path) {
    final normalized = path.replaceAll('\\', '/').toLowerCase();
    // Never touch user media directories under any circumstance.
    if (normalized.contains('/dcim/') ||
        normalized.contains('/pictures/') ||
        normalized.contains('/photos/') ||
        normalized.contains('/download/') ||
        normalized.contains('/downloads/')) {
      return false;
    }
    final tempRoot = Directory.systemTemp.path
        .replaceAll('\\', '/')
        .toLowerCase();
    return normalized.startsWith(tempRoot) ||
        normalized.contains('/cache/') ||
        normalized.contains('/tmp/') ||
        normalized.contains('/scaled_');
  }

  @override
  Future<PickedScreenshot?> pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 75,
    );
    if (file == null) return null;
    try {
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
      return PickedScreenshot(bytes: bytes, mimeType: mime, name: file.name);
    } finally {
      if (isAppOwnedTempPath(file.path)) {
        try {
          final tempFile = File(file.path);
          if (tempFile.existsSync()) tempFile.deleteSync();
        } catch (_) {
          // Non-fatal cleanup error.
        }
      }
    }
  }
}

class InMemoryScreenshotPicker implements ScreenshotPicker {
  InMemoryScreenshotPicker(this.result);
  PickedScreenshot? result;

  @override
  Future<PickedScreenshot?> pickFromGallery() async => result;
}

/// Coordinator for Phase 4 BASIRAH AI Intelligence Center.
///
/// Reuses the existing [BasirahController] (same BYOK API key, model selection,
/// and `GeminiApiClient` — zero duplicate config!).
class BasirahIntelligenceController extends ChangeNotifier {
  BasirahIntelligenceController({
    required this.basirahController,
    BasirahAnalysisRepository? repository,
    MessageAnalysisService? messageService,
    LinkAnalysisService? linkService,
    SituationAnalysisService? situationService,
    GeminiApiClient? apiClient,
    ScreenshotPicker? screenshotPicker,
  })  : _repository = repository ?? BasirahAnalysisRepository(),
        _messageService = messageService ?? const MessageAnalysisService(),
        _linkService = linkService ?? const LinkAnalysisService(),
        _situationService = situationService ?? const SituationAnalysisService(),
        _apiClient = apiClient ?? basirahController.apiClient,
        _screenshotPicker = screenshotPicker ?? DeviceScreenshotPicker();

  final BasirahController basirahController;
  final BasirahAnalysisRepository _repository;
  final MessageAnalysisService _messageService;
  final LinkAnalysisService _linkService;
  final SituationAnalysisService _situationService;
  final GeminiApiClient _apiClient;
  final ScreenshotPicker _screenshotPicker;

  bool _initialized = false;
  bool _isAnalyzing = false;
  bool _saveHistoryEnabled = false;
  List<AnalysisHistoryEntry> _history = const [];
  BasirahConnectionState? _lastErrorState;
  String? _lastErrorMessage;
  AnalysisCancelToken? _activeCancelToken;

  bool get initialized => _initialized;
  bool get isAnalyzing => _isAnalyzing;
  bool get saveHistoryEnabled => _saveHistoryEnabled;
  List<AnalysisHistoryEntry> get history => List.unmodifiable(_history);
  BasirahConnectionState? get lastErrorState => _lastErrorState;
  String? get lastErrorMessage => _lastErrorMessage;

  bool get isAiReady => basirahController.isReady;
  bool get modelSupportsImages =>
      basirahController.selectedModel?.supportsImageInput ?? false;
  bool get modelSupportsStructuredOutput =>
      basirahController.selectedModel?.supportsStructuredOutput ?? false;

  Future<void> init() async {
    final snap = await _repository.load();
    _saveHistoryEnabled = snap.saveHistoryOptIn;
    _history = snap.history;
    _initialized = true;
    notifyListeners();
  }

  void cancelActiveAnalysis() {
    _activeCancelToken?.cancel();
  }

  @override
  void dispose() {
    _activeCancelToken?.cancel();
    super.dispose();
  }

  Future<void> setSaveHistoryEnabled(bool enabled) async {
    _saveHistoryEnabled = enabled;
    notifyListeners();
    await _repository.saveOptIn(enabled);
  }

  Future<void> deleteHistoryEntry(String id) async {
    _history = _history.where((e) => e.id != id).toList();
    notifyListeners();
    await _repository.saveHistory(_history);
  }

  Future<void> clearHistory() async {
    _history = const [];
    notifyListeners();
    await _repository.clearHistory();
  }

  Future<PickedScreenshot?> pickScreenshot() async {
    final picked = await _screenshotPicker.pickFromGallery();
    if (picked == null) return null;
    final sanitized = BasirahPrivacyGuard.validateAndSanitizeImage(picked.bytes);
    if (!sanitized.ok || sanitized.sanitizedBytes == null) {
      _lastErrorMessage = basirahController.appController.strings.basirahInvalidImageError;
      notifyListeners();
      return null;
    }
    return PickedScreenshot(
      bytes: sanitized.sanitizedBytes!,
      mimeType: sanitized.mimeType ?? 'image/jpeg',
      name: picked.name,
    );
  }

  Future<void> _recordHistoryIfOptedIn(
    BasirahAnalysisReport report,
    String title,
  ) async {
    if (!_saveHistoryEnabled) return;
    final entry = AnalysisHistoryEntry(
      id: report.analysisId,
      title: BasirahPrivacyGuard.sanitizePlainText(title),
      report: report,
    );
    _history = [entry, ..._history]
        .take(BasirahAnalysisRepository.maxEntries)
        .toList();
    await _repository.saveHistory(_history);
  }

  Future<BasirahAnalysisReport?> analyzeMessage(String rawMessage) async {
    if (_isAnalyzing) return null;
    final key = basirahController.apiKeyForInput?.trim() ?? '';
    final model = basirahController.selectedModel;
    if (!basirahController.isReady || key.isEmpty || model == null) {
      _lastErrorState = BasirahConnectionState.emptyKey;
      _lastErrorMessage = null;
      notifyListeners();
      return null;
    }

    _isAnalyzing = true;
    _lastErrorState = null;
    _lastErrorMessage = null;
    final token = AnalysisCancelToken();
    _activeCancelToken = token;
    notifyListeners();

    try {
      final report = await _messageService.analyzeMessage(
        rawMessage: rawMessage,
        apiClient: _apiClient,
        apiKey: key,
        modelName: model.name,
        bundle: basirahController.appController.bundle,
        isAr: basirahController.appController.isAr,
        userDisplayName: basirahController.currentUserDisplayName,
        cancelToken: token,
      );
      await _recordHistoryIfOptedIn(
        report,
        basirahController.appController.isAr ? 'تحليل رسالة' : 'Message analysis',
      );
      return report;
    } on AnalysisCancelledException {
      return null;
    } on GeminiApiException catch (e) {
      _lastErrorState = e.errorState;
      _lastErrorMessage = e.safeMessage;
      return null;
    } catch (_) {
      _lastErrorState = BasirahConnectionState.networkError;
      _lastErrorMessage = null;
      return null;
    } finally {
      _isAnalyzing = false;
      _activeCancelToken = null;
      notifyListeners();
    }
  }

  /// Always runs offline Layer 1 + 2 + Layer 4 URL inspection. Optionally runs
  /// Layer 3 AI contextual enhancement when [includeAiContext] is true and
  /// BASIRAH AI is configured.
  Future<BasirahAnalysisReport?> analyzeLink(
    String rawUrl, {
    String contextNote = '',
    bool includeAiContext = false,
  }) async {
    if (_isAnalyzing) return null;
    _isAnalyzing = true;
    _lastErrorState = null;
    _lastErrorMessage = null;
    final token = AnalysisCancelToken();
    _activeCancelToken = token;
    notifyListeners();

    try {
      final inspection = await _linkService.inspectLocally(rawUrl);
      final isAr = basirahController.appController.isAr;
      final bundle = basirahController.appController.bundle;

      BasirahAnalysisReport report;
      final key = basirahController.apiKeyForInput?.trim() ?? '';
      final model = basirahController.selectedModel;

      if (includeAiContext &&
          basirahController.isReady &&
          key.isNotEmpty &&
          model != null &&
          inspection.isValidUrl) {
        try {
          report = await _linkService.enhanceWithAi(
            inspection: inspection,
            contextNote: contextNote,
            apiClient: _apiClient,
            apiKey: key,
            modelName: model.name,
            bundle: bundle,
            isAr: isAr,
            userDisplayName: basirahController.currentUserDisplayName,
            cancelToken: token,
          );
        } on AnalysisCancelledException {
          return null;
        } on GeminiApiException catch (e) {
          _lastErrorState = e.errorState;
          _lastErrorMessage = e.safeMessage;
          report = _linkService.buildLocalReport(
            inspection: inspection,
            bundle: bundle,
            isAr: isAr,
          );
        }
      } else {
        report = _linkService.buildLocalReport(
          inspection: inspection,
          bundle: bundle,
          isAr: isAr,
        );
      }

      await _recordHistoryIfOptedIn(
        report,
        inspection.host.isNotEmpty
            ? inspection.host
            : (isAr ? 'فحص رابط' : 'URL check'),
      );
      return report;
    } finally {
      _isAnalyzing = false;
      _activeCancelToken = null;
      notifyListeners();
    }
  }

  Future<BasirahAnalysisReport?> analyzeSituation(String rawSituation) async {
    if (_isAnalyzing) return null;
    final key = basirahController.apiKeyForInput?.trim() ?? '';
    final model = basirahController.selectedModel;
    if (!basirahController.isReady || key.isEmpty || model == null) {
      _lastErrorState = BasirahConnectionState.emptyKey;
      _lastErrorMessage = null;
      notifyListeners();
      return null;
    }

    _isAnalyzing = true;
    _lastErrorState = null;
    _lastErrorMessage = null;
    final token = AnalysisCancelToken();
    _activeCancelToken = token;
    notifyListeners();

    try {
      final report = await _situationService.analyzeSituation(
        rawSituation: rawSituation,
        apiClient: _apiClient,
        apiKey: key,
        modelName: model.name,
        bundle: basirahController.appController.bundle,
        isAr: basirahController.appController.isAr,
        userDisplayName: basirahController.currentUserDisplayName,
        cancelToken: token,
      );
      await _recordHistoryIfOptedIn(
        report,
        basirahController.appController.isAr ? 'تحليل موقف' : 'Situation analysis',
      );
      return report;
    } on AnalysisCancelledException {
      return null;
    } on GeminiApiException catch (e) {
      _lastErrorState = e.errorState;
      _lastErrorMessage = e.safeMessage;
      return null;
    } catch (_) {
      _lastErrorState = BasirahConnectionState.networkError;
      _lastErrorMessage = null;
      return null;
    } finally {
      _isAnalyzing = false;
      _activeCancelToken = null;
      notifyListeners();
    }
  }

  Future<BasirahAnalysisReport?> analyzeScreenshot({
    required PickedScreenshot screenshot,
    String optionalNote = '',
  }) async {
    if (_isAnalyzing) return null;
    final key = basirahController.apiKeyForInput?.trim() ?? '';
    final model = basirahController.selectedModel;
    if (!basirahController.isReady ||
        key.isEmpty ||
        model == null ||
        !model.supportsImageInput) {
      _lastErrorState = BasirahConnectionState.modelUnavailable;
      _lastErrorMessage = null;
      notifyListeners();
      return null;
    }

    _isAnalyzing = true;
    _lastErrorState = null;
    _lastErrorMessage = null;
    final token = AnalysisCancelToken();
    _activeCancelToken = token;
    notifyListeners();

    try {
      final report = await _messageService.analyzeScreenshot(
        rawImageBytes: screenshot.bytes,
        mimeType: screenshot.mimeType,
        optionalNote: optionalNote,
        apiClient: _apiClient,
        apiKey: key,
        modelName: model.name,
        bundle: basirahController.appController.bundle,
        isAr: basirahController.appController.isAr,
        userDisplayName: basirahController.currentUserDisplayName,
        cancelToken: token,
      );
      await _recordHistoryIfOptedIn(
        report,
        basirahController.appController.isAr
            ? 'تحليل لقطة شاشة'
            : 'Screenshot analysis',
      );
      return report;
    } on AnalysisCancelledException {
      return null;
    } on GeminiApiException catch (e) {
      _lastErrorState = e.errorState;
      _lastErrorMessage = e.safeMessage;
      return null;
    } catch (_) {
      _lastErrorState = BasirahConnectionState.networkError;
      _lastErrorMessage = null;
      return null;
    } finally {
      _isAnalyzing = false;
      _activeCancelToken = null;
      notifyListeners();
    }
  }
}
