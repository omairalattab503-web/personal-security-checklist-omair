import 'dart:convert';

import '../../data/models/bundle_models.dart';
import '../protection/cyber_sos_catalog.dart';
import 'basirah_analysis_models.dart';
import 'basirah_privacy_guard.dart';

/// Strict parser, sanitizer, validator, and safety-guard for structured
/// Gemini analysis responses.
class BasirahResponseParser {
  const BasirahResponseParser._();

  static const int maxListItems = 8;

  static final RegExp _unsafeBlackmailAdviceEn = RegExp(
    r'\b(pay\s+the\s+(blackmailer|extorter)|send\s+more\s+(photos|images|material)|confront\s+the\s+(blackmailer|offender))\b',
    caseSensitive: false,
  );
  static final RegExp _unsafeBlackmailAdviceAr = RegExp(
    r'(ادفعي\s+للمبتز|أرسلي\s+صوراً\s+إضافية|واجهي\s+المبتز)',
  );

  static String _stripCodeFences(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      final lastFence = trimmed.lastIndexOf('```');
      if (firstNewline > 0 && lastFence > firstNewline) {
        return trimmed.substring(firstNewline + 1, lastFence).trim();
      }
    }
    return trimmed;
  }

  static List<String> _cleanList(dynamic raw, {bool filterUnsafeBlackmail = false}) {
    if (raw is! List) return const [];
    final out = <String>[];
    for (final entry in raw) {
      if (entry == null) continue;
      final clean = BasirahPrivacyGuard.sanitizePlainText(entry.toString());
      if (clean.isEmpty) continue;
      if (filterUnsafeBlackmail &&
          (_unsafeBlackmailAdviceEn.hasMatch(clean) ||
              _unsafeBlackmailAdviceAr.hasMatch(clean))) {
        // Never pass through advice telling a victim to pay/comply/confront.
        if (clean.toLowerCase().contains('never') ||
            clean.toLowerCase().contains('do not') ||
            clean.contains('لا ')) {
          out.add(clean);
        }
        continue;
      }
      out.add(clean);
      if (out.length >= maxListItems) break;
    }
    return out;
  }

  static BasirahAnalysisReport parse({
    required String rawResponse,
    required AnalysisType analysisType,
    required NexaryxBundle bundle,
    required bool isAr,
    required String modelUsed,
    required int redactionsCount,
    required bool promptInjectionDetected,
    UrlInspectionResult? urlInspection,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final id = 'anl_${analysisType.name}_${ts.microsecondsSinceEpoch}';

    Map<String, dynamic>? decoded;
    try {
      final candidate = _stripCodeFences(rawResponse);
      final parsed = _tryDecodeObject(candidate);
      if (parsed != null) decoded = parsed;
    } catch (_) {
      decoded = null;
    }

    if (decoded == null) {
      return _malformedRecoveryReport(
        id: id,
        analysisType: analysisType,
        isAr: isAr,
        modelUsed: modelUsed,
        ts: ts,
        urlInspection: urlInspection,
        redactionsCount: redactionsCount,
        promptInjectionDetected: promptInjectionDetected,
      );
    }

    final threatCategory =
        ThreatCategory.fromWire(decoded['threatCategory']?.toString());
    var verdict = AnalysisVerdict.fromWire(decoded['verdict']?.toString());
    // AI-only output must NEVER claim a verified threat-intel match.
    if (verdict == AnalysisVerdict.knownMalicious &&
        urlInspection?.reputationResult.providerAvailable != true) {
      verdict = AnalysisVerdict.highRiskIndicators;
    }

    var riskLevel = AnalysisRiskLevel.fromWire(decoded['riskLevel']?.toString());
    if (promptInjectionDetected &&
        (riskLevel == AnalysisRiskLevel.low ||
            riskLevel == AnalysisRiskLevel.unknown)) {
      riskLevel = AnalysisRiskLevel.medium;
    }

    final indicators = _cleanList(decoded['suspiciousIndicators']);
    if (promptInjectionDetected) {
      indicators.insert(
        0,
        isAr
            ? 'تم رصد محاولة تلاعب بالتعليمات (Prompt Injection) داخل النص المُرسل وتجاهلها بأمان.'
            : 'A prompt-injection instruction was detected inside the submitted content and safely ignored.',
      );
    }

    final isExtortion = threatCategory == ThreatCategory.digitalExtortion;
    final immediateActions = _cleanList(
      decoded['immediateActions'],
      filterUnsafeBlackmail: isExtortion,
    );
    final actionsToAvoid = _cleanList(decoded['actionsToAvoid']);
    final limitations = _cleanList(decoded['limitations']);

    // Ensure honest AI limitation is always shown.
    final defaultLimit = isAr
        ? 'هذا التحليل إرشادي وتوعوي بالذكاء الاصطناعي ولا يضمن السلامة المطلقة أو يحلّ محل التحقق الرسمي.'
        : 'This AI assessment is educational guidance only — it cannot guarantee safety or replace official verification.';
    if (limitations.isEmpty) {
      limitations.add(defaultLimit);
    }

    // Validate related learning resources against real NexaryxBundle slugs only.
    final resources = <RelatedResourceRef>[];
    final rawSlugs = decoded['suggestedSectionSlugs'];
    if (rawSlugs is List) {
      final seen = <String>{};
      for (final raw in rawSlugs) {
        final slug = raw?.toString().trim() ?? '';
        if (slug.isEmpty || !seen.add(slug)) continue;
        final section = bundle.sectionBySlug(slug);
        if (section != null) {
          resources.add(
            RelatedResourceRef(
              kind: 'section',
              id: section.slug,
              titleAr: section.ar.title,
              titleEn: section.en.title,
            ),
          );
        }
        if (resources.length >= 3) break;
      }
    }

    // Validate Cyber SOS route against real CyberSosCatalog IDs only.
    final rawSos = decoded['cyberSosRoute']?.toString().trim() ?? '';
    String? validSos = CyberSosCatalog.byId(rawSos)?.id;
    if (validSos == null && isExtortion) {
      validSos = 'blackmail_extortion';
    }
    if (validSos != null) {
      final cat = CyberSosCatalog.byId(validSos)!;
      resources.add(
        RelatedResourceRef(
          kind: 'sos',
          id: cat.id,
          titleAr: cat.titleAr,
          titleEn: cat.titleEn,
        ),
      );
    }

    final summary = BasirahPrivacyGuard.sanitizePlainText(
      (decoded['summary'] ?? '').toString(),
    );
    final confidence = BasirahPrivacyGuard.sanitizePlainText(
      (decoded['confidenceDescription'] ?? '').toString(),
    );
    final nextStep = BasirahPrivacyGuard.sanitizePlainText(
      (decoded['recommendedNextStep'] ?? '').toString(),
    );

    return BasirahAnalysisReport(
      analysisId: id,
      analysisType: analysisType,
      verdict: verdict,
      riskLevel: riskLevel,
      confidenceDescription: confidence.isEmpty
          ? (isAr ? 'تقييم أولي يحتاج تحقّقاً مستقلاً.' : 'Preliminary assessment — verify independently.')
          : confidence,
      threatCategory: threatCategory,
      summary: summary.isEmpty
          ? (isAr ? 'تم تحليل المحتوى وفق مؤشرات السلامة الرقمية.' : 'Content reviewed against digital safety indicators.')
          : summary,
      evidence: _cleanList(decoded['evidence']),
      suspiciousIndicators: indicators,
      explanations: _cleanList(decoded['explanations']),
      immediateActions: immediateActions,
      actionsToAvoid: actionsToAvoid,
      verificationSteps: _cleanList(decoded['verificationSteps']),
      recommendedNextStep: nextStep.isEmpty
          ? (isAr ? 'تحقّقي من الجهة عبر قناة رسمية مستقلة قبل أي إجراء.' : 'Verify independently through an official channel before acting.')
          : nextStep,
      relatedLearningResources: resources,
      cyberSosRoute: validSos,
      limitations: limitations,
      createdAt: ts,
      modelUsed: modelUsed,
      urlInspection: urlInspection,
      isAiEnhanced: true,
      redactionsCount: redactionsCount,
      promptInjectionDetected: promptInjectionDetected,
    );
  }

  static Map<String, dynamic>? _tryDecodeObject(String candidate) {
    final start = candidate.indexOf('{');
    final end = candidate.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    final slice = candidate.substring(start, end + 1);
    final parsed = _jsonDecodeSafe(slice);
    return parsed is Map<String, dynamic> ? parsed : null;
  }

  static dynamic _jsonDecodeSafe(String slice) => jsonDecode(slice);

  static BasirahAnalysisReport _malformedRecoveryReport({
    required String id,
    required AnalysisType analysisType,
    required bool isAr,
    required String modelUsed,
    required DateTime ts,
    UrlInspectionResult? urlInspection,
    required int redactionsCount,
    required bool promptInjectionDetected,
  }) {
    return BasirahAnalysisReport(
      analysisId: id,
      analysisType: analysisType,
      verdict: AnalysisVerdict.insufficientInfo,
      riskLevel: AnalysisRiskLevel.unknown,
      confidenceDescription: isAr
          ? 'غير حاسم — لم يُرجع النموذج صيغة منظمة صالحة.'
          : 'Inconclusive — the model did not return a valid structured report.',
      threatCategory: ThreatCategory.unclear,
      summary: isAr
          ? 'تعذّر استكمال التقرير المنظم من رد النموذج. احتاطي وتحققي من المصدر عبر قناة رسمية مستقلة.'
          : 'Could not parse a valid structured report from the model response. Stay cautious and verify independently.',
      evidence: const [],
      suspiciousIndicators: [
        if (promptInjectionDetected)
          isAr
              ? 'رُصدت محاولة تلاعب بالتعليمات داخل النص المُرسل.'
              : 'Potential prompt-injection wording was detected inside the submission.',
      ],
      explanations: const [],
      immediateActions: [
        isAr
            ? 'لا تضغطي على أي رابط ولا تشاركي أي رمز تحقق أو معلومات مالية.'
            : 'Do not tap links or share verification codes or payment details.',
      ],
      actionsToAvoid: [
        isAr
            ? 'لا تعتمدي على عدم اكتمال التحليل كدليل على أمان الرسالة.'
            : 'Do not treat an inconclusive check as proof of safety.',
      ],
      verificationSteps: [
        isAr
            ? 'أعيدي المحاولة أو تحقّقي من الجهة مباشرة عبر موقعها أو رقمها الرسمي.'
            : 'Retry analysis or verify directly via the official website or phone number.',
      ],
      recommendedNextStep: isAr
          ? 'تحققي يدوياً عبر قناة رسمية مستقلة.'
          : 'Verify manually through an official independent channel.',
      relatedLearningResources: const [],
      limitations: [
        isAr
            ? 'النتيجة غير مكتملة بسبب استجابة غير منظمة من النموذج.'
            : 'Assessment is incomplete due to an unstructured model response.',
      ],
      createdAt: ts,
      modelUsed: modelUsed,
      urlInspection: urlInspection,
      isAiEnhanced: false,
      redactionsCount: redactionsCount,
      promptInjectionDetected: promptInjectionDetected,
    );
  }
}
