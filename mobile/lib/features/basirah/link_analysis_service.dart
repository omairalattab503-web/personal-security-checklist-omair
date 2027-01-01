import '../../data/models/bundle_models.dart';
import 'basirah_analysis_models.dart';
import 'basirah_analysis_prompt.dart';
import 'basirah_privacy_guard.dart';
import 'basirah_response_parser.dart';
import 'gemini_api_client.dart';

/// Layered URL Intelligence Service:
/// - Layer 1: Deterministic local URL parsing (NEVER fetches or opens URL).
/// - Layer 2: Multi-signal heuristic checks (single weak flag never marks malicious).
/// - Layer 3: Optional BASIRAH AI contextual interpretation (when online & consented).
/// - Layer 4: Optional licensed `UrlReputationProvider` abstraction.
class LinkAnalysisService {
  const LinkAnalysisService({
    this.reputationProvider = const UnavailableUrlReputationProvider(),
  });

  final UrlReputationProvider reputationProvider;

  static const Set<String> _shorteners = {
    'bit.ly',
    'tinyurl.com',
    't.co',
    'goo.gl',
    'ow.ly',
    'is.gd',
    'rb.gy',
    'cutt.ly',
    'tiny.cc',
    'shorturl.at',
    'rebrand.ly',
  };

  static const List<String> _credentialTokens = [
    'login',
    'signin',
    'verify',
    'verification',
    'password',
    'reset',
    'update-account',
    'confirm',
    'secure-bank',
    'wallet',
    'otp',
    'invoice',
    'payment',
    'claim',
  ];

  static const List<String> _knownBrands = [
    'google',
    'apple',
    'microsoft',
    'instagram',
    'whatsapp',
    'facebook',
    'paypal',
    'amazon',
    'netflix',
    'telegram',
    'twitter',
    'snapchat',
    'tiktok',
    'linkedin',
    'dropbox',
  ];

  static final RegExp _ipv4Pattern = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
  static final RegExp _ipv6Pattern = RegExp(r'^\[?[0-9a-fA-F:]+\]?$');
  static final RegExp _cyrillicOrGreek = RegExp(r'[\u0400-\u04FF\u0370-\u03FF]');
  static final RegExp _latinChars = RegExp(r'[a-zA-Z]');

  /// Runs deterministic local Layer 1 + Layer 2 inspection + Layer 4 provider
  /// check without making ANY network call to the submitted URL.
  Future<UrlInspectionResult> inspectLocally(String rawInput) async {
    final trimmed = BasirahPrivacyGuard.clampLength(
      rawInput,
      BasirahPrivacyGuard.maxUrlChars,
    );
    final normalized = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);

    if (uri == null || !uri.hasAuthority || uri.host.trim().isEmpty) {
      final rep = await reputationProvider.checkUrl(trimmed);
      return UrlInspectionResult(
        sanitizedUrl: BasirahPrivacyGuard.sanitizePlainText(trimmed),
        scheme: '',
        host: '',
        isValidUrl: false,
        hasHttps: false,
        hasPunycode: false,
        isIpHost: false,
        hasUserInfoAtSign: trimmed.contains('@'),
        isShortener: false,
        hasSuspiciousPort: false,
        subdomainDepth: 0,
        redactedParamsCount: 0,
        credentialKeywords: const [],
        lookalikeTarget: null,
        hasMixedScript: false,
        heuristicFlagsAr: const ['صيغة الرابط غير مكتملة أو غير صالحة للفحص البنيوي.'],
        heuristicFlagsEn: const ['URL format is incomplete or invalid for structural inspection.'],
        reputationResult: rep,
      );
    }

    final (redactedUrl, redactedCount) =
        BasirahPrivacyGuard.redactUrlQueryParams(uri.toString());
    final scheme = uri.scheme.toLowerCase();
    final hasHttps = scheme == 'https';
    final host = uri.host.toLowerCase();
    final hasPunycode = host.contains('xn--');
    final isIpHost = _ipv4Pattern.hasMatch(host) ||
        (host.contains(':') && _ipv6Pattern.hasMatch(host));
    final hasUserInfoAtSign = uri.userInfo.isNotEmpty || normalized.contains('@');
    final isShortener = _shorteners.contains(host);
    final hasSuspiciousPort =
        uri.hasPort && uri.port != 80 && uri.port != 443;
    final hostLabels = host.split('.').where((l) => l.isNotEmpty).toList();
    final subdomainDepth = hostLabels.length > 2 ? hostLabels.length - 2 : 0;
    final hasMixedScript =
        _cyrillicOrGreek.hasMatch(rawInput) && _latinChars.hasMatch(rawInput);

    final pathAndQuery = '${uri.path} ${uri.query}'.toLowerCase();
    final credHits = <String>[
      for (final token in _credentialTokens)
        if (pathAndQuery.contains(token)) token,
    ];

    final lookalike = _detectLookalikeBrand(hostLabels);

    final flagsAr = <String>[];
    final flagsEn = <String>[];

    if (scheme != 'https' && scheme != 'http') {
      flagsAr.add('البروتوكول غير اعتيادي ($scheme). تجنّبي فتحه.');
      flagsEn.add('Unusual URL scheme ($scheme). Avoid opening it.');
    } else if (!hasHttps) {
      flagsAr.add(
        'الرابط يستخدم HTTP غير المشفر (ملاحظة أمنية وليست دليلاً منفرداً على التصيّد).',
      );
      flagsEn.add(
        'Uses unencrypted HTTP (a security concern, not proof of phishing by itself).',
      );
    }
    if (hasPunycode) {
      flagsAr.add('النطاق يحتوي ترميز Punycode (xn--) وقد يُستخدم لانتحال أسماء معروفة.');
      flagsEn.add('Domain contains Punycode (xn--), which can mimic familiar brands.');
    }
    if (hasMixedScript) {
      flagsAr.add('خلط أحرف من أبجديات مختلفة (مؤشر قوي على محاولة خداع بصري).');
      flagsEn.add('Mixed-script characters detected (strong visual spoofing indicator).');
    }
    if (isIpHost) {
      flagsAr.add('المضيف عنوان IP رقمي بدلاً من اسم نطاق رسمي.');
      flagsEn.add('Host is a raw IP address rather than an official domain name.');
    }
    if (hasUserInfoAtSign) {
      flagsAr.add('الرابط يحتوي رمز @ قبل النطاق الفعلي وقد يُخفي الوجهة الحقيقية.');
      flagsEn.add('Contains an @ symbol before the host, which can disguise the real destination.');
    }
    if (isShortener) {
      flagsAr.add('رابط مختصر يُخفي النطاق الحقيقي (ليس ضاراً تلقائياً لكنه يحتاج حذراً).');
      flagsEn.add('Shortened URL hides the destination domain (not automatically malicious, verify context).');
    }
    if (hasSuspiciousPort) {
      flagsAr.add('منفذ غير قياسي (${uri.port}) في الرابط.');
      flagsEn.add('Non-standard port (${uri.port}) in URL.');
    }
    if (subdomainDepth >= 3) {
      flagsAr.add('عدد كبير من النطاقات الفرعية ($subdomainDepth) قد يُخفي النطاق الأصلي.');
      flagsEn.add('Deep subdomain nesting ($subdomainDepth levels) may obscure the real root domain.');
    }
    if (lookalike != null) {
      flagsAr.add('تشابه مشبوه في اسم النطاق مع العلامة "$lookalike".');
      flagsEn.add('Domain spelling closely resembles "$lookalike".');
    }
    if (credHits.isNotEmpty) {
      flagsAr.add('يحتوي مسار الرابط على كلمات متعلقة بالدخول/الدفع: ${credHits.take(3).join('، ')}.');
      flagsEn.add('URL path contains login/payment keywords: ${credHits.take(3).join(', ')}.');
    }
    if (redactedCount > 0) {
      flagsAr.add('تم إخفاء $redactedCount معاملات حساسة (رموز/مفاتيح) محلياً قبل أي معالجة.');
      flagsEn.add('Redacted $redactedCount sensitive query parameter(s) locally.');
    }

    final rep = await reputationProvider.checkUrl(redactedUrl);

    return UrlInspectionResult(
      sanitizedUrl: redactedUrl,
      scheme: scheme,
      host: host,
      isValidUrl: true,
      hasHttps: hasHttps,
      hasPunycode: hasPunycode,
      isIpHost: isIpHost,
      hasUserInfoAtSign: hasUserInfoAtSign,
      isShortener: isShortener,
      hasSuspiciousPort: hasSuspiciousPort,
      subdomainDepth: subdomainDepth,
      redactedParamsCount: redactedCount,
      credentialKeywords: credHits,
      lookalikeTarget: lookalike,
      hasMixedScript: hasMixedScript,
      heuristicFlagsAr: flagsAr,
      heuristicFlagsEn: flagsEn,
      reputationResult: rep,
    );
  }

  String? _detectLookalikeBrand(List<String> hostLabels) {
    if (hostLabels.length < 2) return null;
    final rootDomain = hostLabels[hostLabels.length - 2];
    final normalized = rootDomain
        .replaceAll('0', 'o')
        .replaceAll('1', 'l')
        .replaceAll('rn', 'm')
        .replaceAll('-', '');

    for (final brand in _knownBrands) {
      // Exact official brand domain label (not lookalike by itself).
      if (rootDomain == brand) continue;
      if (normalized == brand || (rootDomain.contains(brand) && rootDomain != brand)) {
        return brand;
      }
      if (_levenshtein(rootDomain, brand) == 1 && rootDomain.length >= 5) {
        return brand;
      }
    }
    return null;
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);
    for (var i = 0; i < a.length; i++) {
      curr[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a[i] == b[j] ? 0 : 1;
        final del = prev[j + 1] + 1;
        final ins = curr[j] + 1;
        final sub = prev[j] + cost;
        curr[j + 1] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      for (var j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }

  /// Builds an honest local-only report (Layers 1, 2, 4) — works 100% offline.
  BasirahAnalysisReport buildLocalReport({
    required UrlInspectionResult inspection,
    required NexaryxBundle bundle,
    required bool isAr,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    var strongFlags = 0;
    var weakFlags = 0;
    if (inspection.hasPunycode) strongFlags += 2;
    if (inspection.hasMixedScript) strongFlags += 2;
    if (inspection.hasUserInfoAtSign) strongFlags += 2;
    if (inspection.lookalikeTarget != null) strongFlags += 2;
    if (inspection.isIpHost) strongFlags += 1;
    if (inspection.hasSuspiciousPort) strongFlags += 1;
    if (inspection.credentialKeywords.isNotEmpty) strongFlags += 1;
    if (!inspection.hasHttps && inspection.isValidUrl) weakFlags += 1;
    if (inspection.isShortener) weakFlags += 1;
    if (inspection.subdomainDepth >= 3) weakFlags += 1;

    AnalysisVerdict verdict;
    AnalysisRiskLevel risk;
    if (inspection.reputationResult.providerAvailable &&
        inspection.reputationResult.verdict == AnalysisVerdict.knownMalicious) {
      verdict = AnalysisVerdict.knownMalicious;
      risk = AnalysisRiskLevel.critical;
    } else if (!inspection.isValidUrl) {
      verdict = AnalysisVerdict.insufficientInfo;
      risk = AnalysisRiskLevel.unknown;
    } else if (strongFlags >= 3) {
      verdict = AnalysisVerdict.highRiskIndicators;
      risk = AnalysisRiskLevel.high;
    } else if (strongFlags >= 1 || weakFlags >= 2) {
      verdict = AnalysisVerdict.needsVerification;
      risk = AnalysisRiskLevel.medium;
    } else if (weakFlags == 1) {
      verdict = AnalysisVerdict.needsVerification;
      risk = AnalysisRiskLevel.low;
    } else {
      verdict = AnalysisVerdict.noObviousIndicators;
      risk = AnalysisRiskLevel.low;
    }

    final webSection = bundle.sectionBySlug('web-browsing');
    final resources = <RelatedResourceRef>[
      if (webSection != null)
        RelatedResourceRef(
          kind: 'section',
          id: webSection.slug,
          titleAr: webSection.ar.title,
          titleEn: webSection.en.title,
        ),
    ];

    final summary = switch (verdict) {
      AnalysisVerdict.knownMalicious => isAr
          ? 'تطابق الرابط مع قاعدة بيانات سمعة موثّقة كموقع ضار.'
          : 'Matched a verified reputation provider as malicious.',
      AnalysisVerdict.highRiskIndicators => isAr
          ? 'رُصدت عدة مؤشرات خطورة بنيوية في الرابط. يُنصح بعدم فتحه.'
          : 'Multiple structural risk indicators were detected. Avoid opening this link.',
      AnalysisVerdict.needsVerification => isAr
          ? 'الرابط يحتوي ملاحظات تستوجب التحقق المستقل قبل فتحه.'
          : 'This URL shows characteristics that warrant independent verification.',
      AnalysisVerdict.insufficientInfo => isAr
          ? 'صيغة الرابط غير كافية لإتمام الفحص البنيوي.'
          : 'URL format is insufficient for structural inspection.',
      _ => isAr
          ? 'لم تُرصد مؤشرات بنيوية واضحة، لكن ذلك لا يضمن أمان الرابط.'
          : 'No obvious structural red flags found — this does NOT guarantee safety.',
    };

    return BasirahAnalysisReport(
      analysisId: 'url_${ts.microsecondsSinceEpoch}',
      analysisType: AnalysisType.link,
      verdict: verdict,
      riskLevel: risk,
      confidenceDescription: isAr
          ? 'فحص بنيوي محلي فقط (دون فتح الرابط أو الاتصال بقاعدة سمعة حية).'
          : 'Local structural analysis only (link was never fetched or checked against a live feed).',
      threatCategory: strongFlags >= 1 ? ThreatCategory.maliciousLink : ThreatCategory.unclear,
      summary: summary,
      evidence: [
        if (inspection.host.isNotEmpty)
          isAr ? 'النطاق: ${inspection.host}' : 'Host: ${inspection.host}',
        if (inspection.scheme.isNotEmpty)
          isAr ? 'البروتوكول: ${inspection.scheme}' : 'Scheme: ${inspection.scheme}',
      ],
      suspiciousIndicators: inspection.heuristicFlags(isAr),
      explanations: [
        inspection.reputationResult.note(isAr),
        isAr
            ? 'خاصية منفردة مثل غياب HTTPS أو اختصار الرابط لا تثبت وحدها أنه ضار، بل تحتاج تقييم السياق.'
            : 'A single weak signal like HTTP or a shortened URL does not prove phishing on its own.',
      ],
      immediateActions: [
        isAr
            ? 'افتحي الخدمة الرسمية يدوياً من المتصفح أو التطبيق الموثوق بدلاً من الضغط على الرابط.'
            : 'Open the official service manually instead of tapping the link.',
        isAr
            ? 'تحققي من سياق المرسل قبل إدخال أي بيانات دخول أو معلومات دفع.'
            : 'Verify the sender context before entering credentials or payment details.',
      ],
      actionsToAvoid: [
        isAr ? 'لا تُدخلي كلمة مرورك أو رمز OTP بعد فتح رابط غير موثوق.' : 'Never enter passwords or OTP codes via an unverified link.',
        isAr ? 'لا تقومي بتنزيل ملفات غير متوقعة.' : 'Do not download unexpected files.',
      ],
      verificationSteps: [
        isAr
            ? 'قارني اسم النطاق الرئيسي (قبل الامتداد مباشرة) بالموقع الرسمي المعروف.'
            : 'Compare the root domain immediately before the TLD with the official website.',
      ],
      recommendedNextStep: isAr
          ? (strongFlags >= 1
              ? 'تجنّبي فتح الرابط وراجعي الجهة عبر قناة رسمية.'
              : 'تحققي من المرسل ولا تترددي في تفعيل التحليل السياقي عبر بصيرة AI عند الاتصال بالإنترنت.')
          : (strongFlags >= 1
              ? 'Avoid opening the link and verify via an official channel.'
              : 'Verify the sender context; optionally run AI contextual analysis when online.'),
      relatedLearningResources: resources,
      cyberSosRoute: strongFlags >= 3 ? 'phishing_fraud' : null,
      limitations: [
        isAr
            ? 'لا يقوم التطبيق بفتح الرابط أو فحص محتواه عن بُعد حفاظاً على خصوصيتكِ وأمانكِ.'
            : 'CYBERELLE never fetches or visits submitted URLs for your safety and privacy.',
        inspection.reputationResult.note(isAr),
      ],
      createdAt: ts,
      urlInspection: inspection,
      isAiEnhanced: false,
      redactionsCount: inspection.redactedParamsCount,
    );
  }

  /// Optional Layer 3 AI contextual enhancement using the user's configured
  /// Gemini model (only invoked after explicit user consent).
  Future<BasirahAnalysisReport> enhanceWithAi({
    required UrlInspectionResult inspection,
    required String contextNote,
    required GeminiApiClient apiClient,
    required String apiKey,
    required String modelName,
    required NexaryxBundle bundle,
    required bool isAr,
    String? userDisplayName,
    AnalysisCancelToken? cancelToken,
  }) async {
    final redaction = BasirahPrivacyGuard.redactSensitiveData(contextNote);
    final injectionHits =
        BasirahPrivacyGuard.detectPromptInjectionPatterns(contextNote);
    final extra = '''
Sanitized URL: ${inspection.sanitizedUrl}
Host: ${inspection.host}
Local heuristic flags: ${inspection.heuristicFlagsEn.join(' | ')}
Reputation provider available: ${inspection.reputationResult.providerAvailable}
''';

    final raw = await apiClient.generateStructuredAnalysis(
      apiKey: apiKey,
      modelName: modelName,
      systemInstruction: BasirahAnalysisPrompt.buildSystemInstruction(
        userDisplayName: userDisplayName,
        preferArabic: isAr,
      ),
      userPrompt: BasirahAnalysisPrompt.wrapUntrustedSubmission(
        type: AnalysisType.link,
        sanitizedContent: redaction.sanitizedText.isEmpty
            ? inspection.sanitizedUrl
            : '${inspection.sanitizedUrl}\nContext: ${redaction.sanitizedText}',
        extraContext: extra,
        hasPromptInjectionWarning: injectionHits.isNotEmpty,
      ),
      responseSchema: BasirahAnalysisPrompt.geminiResponseSchema,
      cancelToken: cancelToken,
    );

    return BasirahResponseParser.parse(
      rawResponse: raw,
      analysisType: AnalysisType.link,
      bundle: bundle,
      isAr: isAr,
      modelUsed: modelName,
      redactionsCount: redaction.redactionsCount + inspection.redactedParamsCount,
      promptInjectionDetected: injectionHits.isNotEmpty,
      urlInspection: inspection,
    );
  }
}
