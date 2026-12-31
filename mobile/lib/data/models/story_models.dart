/// Categories for the Real-World Cybersecurity Stories library.
enum StoryCategory {
  socialEngineering,
  aiDeepfakes,
  securityBreaches;

  static StoryCategory fromString(String raw) {
    return switch (raw.trim()) {
      'social_engineering' || 'socialEngineering' => StoryCategory.socialEngineering,
      'ai_deepfakes' || 'aiDeepfakes' => StoryCategory.aiDeepfakes,
      _ => StoryCategory.securityBreaches,
    };
  }
}

/// Factual incident classification so users never confuse breaches, fraud, and thwarted attempts.
enum IncidentStatus {
  confirmedBreach,
  financialFraud,
  thwartedAttempt;

  static IncidentStatus fromString(String raw) {
    return switch (raw.trim()) {
      'financial_fraud' || 'financialFraud' => IncidentStatus.financialFraud,
      'thwarted_attempt' || 'thwartedAttempt' => IncidentStatus.thwartedAttempt,
      _ => IncidentStatus.confirmedBreach,
    };
  }
}

class StoryQuizQuestion {
  const StoryQuizQuestion({
    required this.questionAr,
    required this.questionEn,
    required this.optionsAr,
    required this.optionsEn,
    required this.correctIndex,
    required this.explanationAr,
    required this.explanationEn,
  });

  final String questionAr;
  final String questionEn;
  final List<String> optionsAr;
  final List<String> optionsEn;
  final int correctIndex;
  final String explanationAr;
  final String explanationEn;

  String question(bool isAr) => isAr ? questionAr : questionEn;
  List<String> options(bool isAr) => isAr ? optionsAr : optionsEn;
  String explanation(bool isAr) => isAr ? explanationAr : explanationEn;

  factory StoryQuizQuestion.fromJson(Map<String, dynamic> json) {
    final optsAr = (json['optionsAr'] as List?)?.map((e) => e.toString()).toList() ?? const [];
    final optsEn = (json['optionsEn'] as List?)?.map((e) => e.toString()).toList() ?? optsAr;
    return StoryQuizQuestion(
      questionAr: (json['questionAr'] ?? '').toString(),
      questionEn: (json['questionEn'] ?? json['questionAr'] ?? '').toString(),
      optionsAr: optsAr,
      optionsEn: optsEn,
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
      explanationAr: (json['explanationAr'] ?? '').toString(),
      explanationEn: (json['explanationEn'] ?? json['explanationAr'] ?? '').toString(),
    );
  }
}

class StoryReference {
  const StoryReference({
    required this.titleAr,
    required this.titleEn,
    required this.url,
  });

  final String titleAr;
  final String titleEn;
  final String url;

  String title(bool isAr) => isAr ? titleAr : titleEn;

  factory StoryReference.fromJson(Map<String, dynamic> json) {
    return StoryReference(
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? json['titleAr'] ?? '').toString(),
      url: (json['url'] ?? '').toString().trim(),
    );
  }
}

class CyberStory {
  const CyberStory({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.summaryAr,
    required this.summaryEn,
    required this.category,
    required this.categoryLabelAr,
    required this.categoryLabelEn,
    required this.status,
    required this.isAiPowered,
    required this.organizationAr,
    required this.organizationEn,
    required this.incidentDate,
    required this.readingMinutes,
    required this.imageAsset,
    required this.whatHappened,
    required this.howItHappened,
    required this.contributingFactors,
    required this.impact,
    required this.discoveryAndResponse,
    required this.keyFacts,
    required this.lessonsLearned,
    required this.howToProtect,
    required this.whatWouldYouDo,
    required this.preventionChecklist,
    required this.quiz,
    required this.references,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String summaryAr;
  final String summaryEn;
  final StoryCategory category;
  final String categoryLabelAr;
  final String categoryLabelEn;
  final IncidentStatus status;
  final bool isAiPowered;
  final String organizationAr;
  final String organizationEn;
  final String incidentDate;
  final int readingMinutes;
  final String imageAsset;
  final String whatHappened;
  final String howItHappened;
  final String contributingFactors;
  final String impact;
  final String discoveryAndResponse;
  final List<String> keyFacts;
  final List<String> lessonsLearned;
  final List<String> howToProtect;
  final List<String> whatWouldYouDo;
  final List<String> preventionChecklist;
  final List<StoryQuizQuestion> quiz;
  final List<StoryReference> references;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String summary(bool isAr) => isAr ? summaryAr : summaryEn;
  String categoryLabel(bool isAr) => isAr ? categoryLabelAr : categoryLabelEn;
  String organization(bool isAr) => isAr ? organizationAr : organizationEn;

  factory CyberStory.fromJson(Map<String, dynamic> json) {
    List<String> strList(String key) =>
        (json[key] as List?)?.map((e) => e.toString()).toList(growable: false) ?? const [];

    return CyberStory(
      id: (json['id'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? json['titleAr'] ?? '').toString(),
      summaryAr: (json['summaryAr'] ?? '').toString(),
      summaryEn: (json['summaryEn'] ?? json['summaryAr'] ?? '').toString(),
      category: StoryCategory.fromString((json['category'] ?? '').toString()),
      categoryLabelAr: (json['categoryLabelAr'] ?? '').toString(),
      categoryLabelEn: (json['categoryLabelEn'] ?? json['categoryLabelAr'] ?? '').toString(),
      status: IncidentStatus.fromString((json['status'] ?? '').toString()),
      isAiPowered: json['isAiPowered'] == true,
      organizationAr: (json['organizationAr'] ?? '').toString(),
      organizationEn: (json['organizationEn'] ?? json['organizationAr'] ?? '').toString(),
      incidentDate: (json['incidentDate'] ?? '').toString(),
      readingMinutes: (json['readingMinutes'] as num?)?.toInt() ?? 4,
      imageAsset: (json['imageAsset'] ?? '').toString(),
      whatHappened: (json['whatHappened'] ?? '').toString(),
      howItHappened: (json['howItHappened'] ?? '').toString(),
      contributingFactors: (json['contributingFactors'] ?? '').toString(),
      impact: (json['impact'] ?? '').toString(),
      discoveryAndResponse: (json['discoveryAndResponse'] ?? '').toString(),
      keyFacts: strList('keyFacts'),
      lessonsLearned: strList('lessonsLearned'),
      howToProtect: strList('howToProtect'),
      whatWouldYouDo: strList('whatWouldYouDo'),
      preventionChecklist: strList('preventionChecklist'),
      quiz: (json['quiz'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(StoryQuizQuestion.fromJson)
              .toList(growable: false) ??
          const [],
      references: (json['references'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(StoryReference.fromJson)
              .toList(growable: false) ??
          const [],
    );
  }
}

class StoriesCatalog {
  const StoriesCatalog({required this.stories});

  final List<CyberStory> stories;

  factory StoriesCatalog.fromJson(Map<String, dynamic> json) {
    final raw = json['stories'];
    if (raw is! List) return const StoriesCatalog(stories: []);
    return StoriesCatalog(
      stories: raw
          .whereType<Map<String, dynamic>>()
          .map(CyberStory.fromJson)
          .toList(growable: false),
    );
  }
}
