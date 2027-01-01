import '../../data/models/bundle_models.dart';
import 'basirah_analysis_models.dart';
import 'basirah_analysis_prompt.dart';
import 'basirah_privacy_guard.dart';
import 'basirah_response_parser.dart';
import 'gemini_api_client.dart';

/// Guided cybersecurity situation analyzer mapping natural-language incidents
/// to defensive advice, existing educational lessons, and Cyber SOS workflows.
class SituationAnalysisService {
  const SituationAnalysisService();

  Future<BasirahAnalysisReport> analyzeSituation({
    required String rawSituation,
    required GeminiApiClient apiClient,
    required String apiKey,
    required String modelName,
    required NexaryxBundle bundle,
    required bool isAr,
    String? userDisplayName,
    AnalysisCancelToken? cancelToken,
  }) async {
    final bounded = BasirahPrivacyGuard.clampLength(
      rawSituation,
      BasirahPrivacyGuard.maxSituationChars,
    );
    final redaction = BasirahPrivacyGuard.redactSensitiveData(bounded);
    final injections = BasirahPrivacyGuard.detectPromptInjectionPatterns(bounded);

    final raw = await apiClient.generateStructuredAnalysis(
      apiKey: apiKey,
      modelName: modelName,
      systemInstruction: BasirahAnalysisPrompt.buildSystemInstruction(
        userDisplayName: userDisplayName,
        preferArabic: isAr,
      ),
      userPrompt: BasirahAnalysisPrompt.wrapUntrustedSubmission(
        type: AnalysisType.situation,
        sanitizedContent: redaction.sanitizedText,
        extraContext:
            'Assess urgency calmly. If immediate physical danger or blackmail/sextortion appears, prioritize safety and map to the exact Cyber SOS workflow ID.',
        hasPromptInjectionWarning: injections.isNotEmpty,
      ),
      responseSchema: BasirahAnalysisPrompt.geminiResponseSchema,
      cancelToken: cancelToken,
    );

    return BasirahResponseParser.parse(
      rawResponse: raw,
      analysisType: AnalysisType.situation,
      bundle: bundle,
      isAr: isAr,
      modelUsed: modelName,
      redactionsCount: redaction.redactionsCount,
      promptInjectionDetected: injections.isNotEmpty,
    );
  }
}
