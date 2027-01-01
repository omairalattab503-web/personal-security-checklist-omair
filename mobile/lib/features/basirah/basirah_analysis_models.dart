/// Strongly typed models for Phase 4 — BASIRAH AI Intelligence & Analysis.

enum AnalysisType {
  message,
  link,
  situation,
  screenshot;

  static AnalysisType fromWire(String? raw) {
    for (final v in AnalysisType.values) {
      if (v.name == raw) return v;
    }
    return AnalysisType.message;
  }
}

enum AnalysisVerdict {
  likelySuspicious,
  highRiskIndicators,
  needsVerification,
  noObviousIndicators,
  insufficientInfo,
  knownMalicious,
  reputationUnavailable;

  static AnalysisVerdict fromWire(String? raw) {
    for (final v in AnalysisVerdict.values) {
      if (v.name == raw) return v;
    }
    return AnalysisVerdict.insufficientInfo;
  }
}

enum AnalysisRiskLevel {
  low,
  medium,
  high,
  critical,
  unknown;

  static AnalysisRiskLevel fromWire(String? raw) {
    for (final v in AnalysisRiskLevel.values) {
      if (v.name == raw) return v;
    }
    return AnalysisRiskLevel.unknown;
  }
}

enum ThreatCategory {
  phishing,
  credentialTheft,
  financialFraud,
  socialEngineering,
  fakeAccountWarning,
  impersonation,
  suspiciousPayment,
  fakeJobOffer,
  prizeScam,
  deliveryScam,
  otpTheft,
  romanceScam,
  digitalExtortion,
  suspiciousAttachment,
  maliciousLink,
  accountTakeover,
  digitalHarassment,
  privacyRisk,
  unclear;

  static ThreatCategory fromWire(String? raw) {
    for (final v in ThreatCategory.values) {
      if (v.name == raw) return v;
    }
    return ThreatCategory.unclear;
  }
}

/// Optional Layer 4 URL reputation lookup result.
class UrlReputationResult {
  const UrlReputationResult({
    required this.providerAvailable,
    required this.verdict,
    required this.noteAr,
    required this.noteEn,
  });

  final bool providerAvailable;
  final AnalysisVerdict verdict;
  final String noteAr;
  final String noteEn;

  String note(bool isAr) => isAr ? noteAr : noteEn;
}

/// Abstraction for future licensed URL reputation services (e.g., Web Risk or
/// privacy-preserving hash-prefix lookup). Never hardcode third-party API keys.
abstract class UrlReputationProvider {
  bool get isConfigured;
  String get providerName;
  Future<UrlReputationResult> checkUrl(String sanitizedUrl);
}

class UnavailableUrlReputationProvider implements UrlReputationProvider {
  const UnavailableUrlReputationProvider();

  @override
  bool get isConfigured => false;

  @override
  String get providerName => 'none';

  @override
  Future<UrlReputationResult> checkUrl(String sanitizedUrl) async =>
      const UrlReputationResult(
        providerAvailable: false,
        verdict: AnalysisVerdict.reputationUnavailable,
        noteAr:
            'خدمة سمعة الروابط المباشرة غير مفعّلة حالياً. الفحص يعتمد على التحليل البنيوي المحلي فقط.',
        noteEn:
            'Live URL reputation service is not configured. Assessment relies on local structural analysis only.',
      );
}

/// Deterministic Layer 1 & Layer 2 URL inspection payload.
class UrlInspectionResult {
  const UrlInspectionResult({
    required this.sanitizedUrl,
    required this.scheme,
    required this.host,
    required this.isValidUrl,
    required this.hasHttps,
    required this.hasPunycode,
    required this.isIpHost,
    required this.hasUserInfoAtSign,
    required this.isShortener,
    required this.hasSuspiciousPort,
    required this.subdomainDepth,
    required this.redactedParamsCount,
    required this.credentialKeywords,
    required this.lookalikeTarget,
    required this.hasMixedScript,
    required this.heuristicFlagsAr,
    required this.heuristicFlagsEn,
    required this.reputationResult,
  });

  final String sanitizedUrl;
  final String scheme;
  final String host;
  final bool isValidUrl;
  final bool hasHttps;
  final bool hasPunycode;
  final bool isIpHost;
  final bool hasUserInfoAtSign;
  final bool isShortener;
  final bool hasSuspiciousPort;
  final int subdomainDepth;
  final int redactedParamsCount;
  final List<String> credentialKeywords;
  final String? lookalikeTarget;
  final bool hasMixedScript;
  final List<String> heuristicFlagsAr;
  final List<String> heuristicFlagsEn;
  final UrlReputationResult reputationResult;

  List<String> heuristicFlags(bool isAr) =>
      isAr ? heuristicFlagsAr : heuristicFlagsEn;

  factory UrlInspectionResult.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic v) => [
          if (v is List)
            for (final e in v)
              if (e != null && e.toString().isNotEmpty) e.toString(),
        ];
    return UrlInspectionResult(
      sanitizedUrl: (json['sanitizedUrl'] ?? '').toString(),
      scheme: (json['scheme'] ?? '').toString(),
      host: (json['host'] ?? '').toString(),
      isValidUrl: json['isValidUrl'] == true,
      hasHttps: json['hasHttps'] == true,
      hasPunycode: json['hasPunycode'] == true,
      isIpHost: json['isIpHost'] == true,
      hasUserInfoAtSign: json['hasUserInfoAtSign'] == true,
      isShortener: json['isShortener'] == true,
      hasSuspiciousPort: json['hasSuspiciousPort'] == true,
      subdomainDepth: json['subdomainDepth'] is int ? json['subdomainDepth'] as int : 0,
      redactedParamsCount:
          json['redactedParamsCount'] is int ? json['redactedParamsCount'] as int : 0,
      credentialKeywords: strList(json['credentialKeywords']),
      lookalikeTarget: json['lookalikeTarget']?.toString(),
      hasMixedScript: json['hasMixedScript'] == true,
      heuristicFlagsAr: strList(json['heuristicFlagsAr']),
      heuristicFlagsEn: strList(json['heuristicFlagsEn']),
      reputationResult: UrlReputationResult(
        providerAvailable: json['repAvailable'] == true,
        verdict: AnalysisVerdict.fromWire(json['repVerdict']?.toString()),
        noteAr: (json['repNoteAr'] ?? '').toString(),
        noteEn: (json['repNoteEn'] ?? '').toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'sanitizedUrl': sanitizedUrl,
        'scheme': scheme,
        'host': host,
        'isValidUrl': isValidUrl,
        'hasHttps': hasHttps,
        'hasPunycode': hasPunycode,
        'isIpHost': isIpHost,
        'hasUserInfoAtSign': hasUserInfoAtSign,
        'isShortener': isShortener,
        'hasSuspiciousPort': hasSuspiciousPort,
        'subdomainDepth': subdomainDepth,
        'redactedParamsCount': redactedParamsCount,
        'credentialKeywords': credentialKeywords,
        if (lookalikeTarget != null) 'lookalikeTarget': lookalikeTarget,
        'hasMixedScript': hasMixedScript,
        'heuristicFlagsAr': heuristicFlagsAr,
        'heuristicFlagsEn': heuristicFlagsEn,
        'repAvailable': reputationResult.providerAvailable,
        'repVerdict': reputationResult.verdict.name,
        'repNoteAr': reputationResult.noteAr,
        'repNoteEn': reputationResult.noteEn,
      };
}

/// Verified reference pointing exclusively to real CYBERELLE resources.
class RelatedResourceRef {
  const RelatedResourceRef({
    required this.kind, // 'section' | 'pathway' | 'checklist' | 'sos'
    required this.id,
    required this.titleAr,
    required this.titleEn,
  });

  final String kind;
  final String id;
  final String titleAr;
  final String titleEn;

  String title(bool isAr) => isAr ? titleAr : titleEn;

  factory RelatedResourceRef.fromJson(Map<String, dynamic> json) =>
      RelatedResourceRef(
        kind: (json['kind'] ?? 'section').toString(),
        id: (json['id'] ?? '').toString(),
        titleAr: (json['titleAr'] ?? '').toString(),
        titleEn: (json['titleEn'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'id': id,
        'titleAr': titleAr,
        'titleEn': titleEn,
      };
}

/// Complete structured security assessment report rendered in the premium UI.
class BasirahAnalysisReport {
  const BasirahAnalysisReport({
    required this.analysisId,
    required this.analysisType,
    required this.verdict,
    required this.riskLevel,
    required this.confidenceDescription,
    required this.threatCategory,
    required this.summary,
    required this.evidence,
    required this.suspiciousIndicators,
    required this.explanations,
    required this.immediateActions,
    required this.actionsToAvoid,
    required this.verificationSteps,
    required this.recommendedNextStep,
    required this.relatedLearningResources,
    required this.limitations,
    required this.createdAt,
    this.cyberSosRoute,
    this.modelUsed,
    this.urlInspection,
    this.isAiEnhanced = false,
    this.fromOfflineScenario = false,
    this.redactionsCount = 0,
    this.promptInjectionDetected = false,
  });

  final String analysisId;
  final AnalysisType analysisType;
  final AnalysisVerdict verdict;
  final AnalysisRiskLevel riskLevel;
  final String confidenceDescription;
  final ThreatCategory threatCategory;
  final String summary;
  final List<String> evidence;
  final List<String> suspiciousIndicators;
  final List<String> explanations;
  final List<String> immediateActions;
  final List<String> actionsToAvoid;
  final List<String> verificationSteps;
  final String recommendedNextStep;
  final List<RelatedResourceRef> relatedLearningResources;
  final String? cyberSosRoute;
  final List<String> limitations;
  final DateTime createdAt;
  final String? modelUsed;
  final UrlInspectionResult? urlInspection;
  final bool isAiEnhanced;
  final bool fromOfflineScenario;
  final int redactionsCount;
  final bool promptInjectionDetected;

  factory BasirahAnalysisReport.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic v) => [
          if (v is List)
            for (final e in v)
              if (e != null && e.toString().isNotEmpty) e.toString(),
        ];
    final rawRes = json['relatedLearningResources'];
    final resources = <RelatedResourceRef>[
      if (rawRes is List)
        for (final r in rawRes)
          if (r is Map<String, dynamic>) RelatedResourceRef.fromJson(r),
    ];
    return BasirahAnalysisReport(
      analysisId: (json['analysisId'] ?? '').toString(),
      analysisType: AnalysisType.fromWire(json['analysisType']?.toString()),
      verdict: AnalysisVerdict.fromWire(json['verdict']?.toString()),
      riskLevel: AnalysisRiskLevel.fromWire(json['riskLevel']?.toString()),
      confidenceDescription: (json['confidenceDescription'] ?? '').toString(),
      threatCategory: ThreatCategory.fromWire(json['threatCategory']?.toString()),
      summary: (json['summary'] ?? '').toString(),
      evidence: strList(json['evidence']),
      suspiciousIndicators: strList(json['suspiciousIndicators']),
      explanations: strList(json['explanations']),
      immediateActions: strList(json['immediateActions']),
      actionsToAvoid: strList(json['actionsToAvoid']),
      verificationSteps: strList(json['verificationSteps']),
      recommendedNextStep: (json['recommendedNextStep'] ?? '').toString(),
      relatedLearningResources: resources,
      cyberSosRoute: json['cyberSosRoute']?.toString(),
      limitations: strList(json['limitations']),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      modelUsed: json['modelUsed']?.toString(),
      urlInspection: json['urlInspection'] is Map<String, dynamic>
          ? UrlInspectionResult.fromJson(
              json['urlInspection'] as Map<String, dynamic>,
            )
          : null,
      isAiEnhanced: json['isAiEnhanced'] == true,
      fromOfflineScenario: json['fromOfflineScenario'] == true,
      redactionsCount:
          json['redactionsCount'] is int ? json['redactionsCount'] as int : 0,
      promptInjectionDetected: json['promptInjectionDetected'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'analysisId': analysisId,
        'analysisType': analysisType.name,
        'verdict': verdict.name,
        'riskLevel': riskLevel.name,
        'confidenceDescription': confidenceDescription,
        'threatCategory': threatCategory.name,
        'summary': summary,
        'evidence': evidence,
        'suspiciousIndicators': suspiciousIndicators,
        'explanations': explanations,
        'immediateActions': immediateActions,
        'actionsToAvoid': actionsToAvoid,
        'verificationSteps': verificationSteps,
        'recommendedNextStep': recommendedNextStep,
        'relatedLearningResources': [
          for (final r in relatedLearningResources) r.toJson(),
        ],
        if (cyberSosRoute != null) 'cyberSosRoute': cyberSosRoute,
        'limitations': limitations,
        'createdAt': createdAt.toIso8601String(),
        if (modelUsed != null) 'modelUsed': modelUsed,
        if (urlInspection != null) 'urlInspection': urlInspection!.toJson(),
        'isAiEnhanced': isAiEnhanced,
        'fromOfflineScenario': fromOfflineScenario,
        'redactionsCount': redactionsCount,
        'promptInjectionDetected': promptInjectionDetected,
      };
}

/// Opt-in metadata record stored in `BasirahAnalysisRepository`.
/// NEVER stores raw user message text, screenshots, or API keys.
class AnalysisHistoryEntry {
  const AnalysisHistoryEntry({
    required this.id,
    required this.title,
    required this.report,
  });

  final String id;
  final String title;
  final BasirahAnalysisReport report;

  factory AnalysisHistoryEntry.fromJson(Map<String, dynamic> json) =>
      AnalysisHistoryEntry(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        report: BasirahAnalysisReport.fromJson(
          json['report'] is Map<String, dynamic>
              ? json['report'] as Map<String, dynamic>
              : const {},
        ),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'report': report.toJson(),
      };
}
