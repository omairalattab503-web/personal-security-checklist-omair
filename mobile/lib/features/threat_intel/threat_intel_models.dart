import 'package:flutter/material.dart';

/// All 12 required Phase 5 awareness categories.
enum ThreatCategory {
  phishingSocialEngineering('phishing_social_engineering', Icons.phishing_rounded),
  accountTakeover('account_takeover', Icons.no_accounts_rounded),
  financialFraud('financial_fraud', Icons.account_balance_wallet_outlined),
  onlineBlackmail('online_blackmail', Icons.report_problem_outlined),
  digitalHarassment('digital_harassment', Icons.person_off_outlined),
  identityImpersonation('identity_impersonation', Icons.badge_outlined),
  maliciousApps('malicious_apps', Icons.app_blocking_outlined),
  privacyViolations('privacy_violations', Icons.visibility_off_outlined),
  deviceSecurity('device_security', Icons.phone_android_rounded),
  softwareVulnerabilities('software_vulnerabilities', Icons.system_security_update_warning_outlined),
  aiPoweredScams('ai_powered_scams', Icons.auto_awesome_outlined),
  socialMediaThreats('social_media_threats', Icons.forum_outlined);

  const ThreatCategory(this.id, this.icon);

  final String id;
  final IconData icon;

  static ThreatCategory? fromId(String? raw) {
    if (raw == null) return null;
    for (final v in values) {
      if (v.id == raw.trim()) return v;
    }
    return null;
  }
}

/// Editorial classification distinguishing verified advisories from evergreen guidance.
enum ThreatContentType {
  verifiedAdvisory('verified_advisory'),
  verifiedIncident('verified_incident'),
  awarenessGuidance('awareness_guidance'),
  educationalScenario('educational_scenario'),
  vulnerabilityNotice('vulnerability_notice'),
  correctedAdvisory('corrected_advisory');

  const ThreatContentType(this.id);

  final String id;

  static ThreatContentType? fromId(String? raw) {
    if (raw == null) return null;
    for (final v in values) {
      if (v.id == raw.trim()) return v;
    }
    return null;
  }
}

/// Source-backed severity level (independent from personal relevance).
enum ThreatSeverity {
  critical('critical', 5),
  high('high', 4),
  moderate('moderate', 3),
  low('low', 2),
  informational('informational', 1);

  const ThreatSeverity(this.id, this.rank);

  final String id;
  final int rank;

  static ThreatSeverity? fromId(String? raw) {
    if (raw == null) return null;
    for (final v in values) {
      if (v.id == raw.trim().toLowerCase()) return v;
    }
    return null;
  }
}

/// Local privacy-preserving personal relevance classification.
enum ThreatRelevance {
  highlyRelevant('highly_relevant', 3),
  potentiallyRelevant('potentially_relevant', 2),
  generalAwareness('general_awareness', 1);

  const ThreatRelevance(this.id, this.rank);

  final String id;
  final int rank;
}

enum ThreatPublicationStatus {
  published('published'),
  updated('updated'),
  expired('expired'),
  draft('draft');

  const ThreatPublicationStatus(this.id);

  final String id;

  static ThreatPublicationStatus? fromId(String? raw) {
    if (raw == null) return null;
    for (final v in values) {
      if (v.id == raw.trim().toLowerCase()) return v;
    }
    return null;
  }
}

enum NotificationCadence {
  off('off'),
  daily('daily'),
  weekly('weekly');

  const NotificationCadence(this.id);

  final String id;

  static NotificationCadence fromId(String? raw) {
    for (final v in values) {
      if (v.id == raw) return v;
    }
    return NotificationCadence.weekly;
  }
}

enum ThreatSyncStatus {
  idle,
  loading,
  refreshing,
  upToDate,
  offline,
  partialFailure,
  error,
  invalidContent,
}

/// Verified official or first-party platform source metadata.
class ThreatSource {
  const ThreatSource({
    required this.id,
    required this.name,
    required this.host,
    required this.officialUrl,
    this.feedUrl,
    required this.feedFormat,
    required this.category,
    required this.verifiedAt,
    required this.usageNoteAr,
    required this.usageNoteEn,
    this.isAutomatedDraftSource = false,
  });

  final String id;
  final String name;
  final String host;
  final String officialUrl;
  final String? feedUrl;
  final String feedFormat; // 'json', 'rss', 'html_manual', 'api'
  final String category; // 'government', 'platform', 'cert', 'womens_safety'
  final String verifiedAt;
  final String usageNoteAr;
  final String usageNoteEn;
  final bool isAutomatedDraftSource;

  String usageNote(bool isAr) => isAr ? usageNoteAr : usageNoteEn;
}

/// Bilingual published cybersecurity alert / awareness advisory.
class ThreatAlert {
  const ThreatAlert({
    required this.id,
    required this.contentType,
    required this.titleAr,
    required this.titleEn,
    required this.summaryAr,
    required this.summaryEn,
    required this.explanationAr,
    required this.explanationEn,
    required this.whyItMattersAr,
    required this.whyItMattersEn,
    required this.whoAffectedAr,
    required this.whoAffectedEn,
    required this.category,
    required this.severity,
    required this.affectedPlatforms,
    required this.affectedProducts,
    required this.geographicRelevance,
    required this.warningSignsAr,
    required this.warningSignsEn,
    required this.recommendedActionsAr,
    required this.recommendedActionsEn,
    required this.avoidActionsAr,
    required this.avoidActionsEn,
    required this.sourceOrg,
    required this.sourceUrl,
    required this.publishedAt,
    required this.lastVerifiedAt,
    required this.reviewExpiresAt,
    required this.relatedLessonSlugs,
    required this.relatedChecklistIds,
    this.relatedCyberSosId,
    this.imageAsset,
    required this.publicationStatus,
    this.cveId,
    this.cvssNote,
    this.technicalDetailsAr,
    this.technicalDetailsEn,
    this.isExpired = false,
  });

  final String id;
  final ThreatContentType contentType;
  final String titleAr;
  final String titleEn;
  final String summaryAr;
  final String summaryEn;
  final String explanationAr;
  final String explanationEn;
  final String whyItMattersAr;
  final String whyItMattersEn;
  final String whoAffectedAr;
  final String whoAffectedEn;
  final ThreatCategory category;
  final ThreatSeverity severity;
  final List<String> affectedPlatforms;
  final List<String> affectedProducts;
  final String geographicRelevance;
  final List<String> warningSignsAr;
  final List<String> warningSignsEn;
  final List<String> recommendedActionsAr;
  final List<String> recommendedActionsEn;
  final List<String> avoidActionsAr;
  final List<String> avoidActionsEn;
  final String sourceOrg;
  final String sourceUrl;
  final DateTime publishedAt;
  final DateTime lastVerifiedAt;
  final DateTime reviewExpiresAt;
  final List<String> relatedLessonSlugs;
  final List<String> relatedChecklistIds;
  final String? relatedCyberSosId;
  final String? imageAsset;
  final ThreatPublicationStatus publicationStatus;
  final String? cveId;
  final String? cvssNote;
  final String? technicalDetailsAr;
  final String? technicalDetailsEn;
  final bool isExpired;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String summary(bool isAr) => isAr ? summaryAr : summaryEn;
  String explanation(bool isAr) => isAr ? explanationAr : explanationEn;
  String whyItMatters(bool isAr) => isAr ? whyItMattersAr : whyItMattersEn;
  String whoAffected(bool isAr) => isAr ? whoAffectedAr : whoAffectedEn;
  List<String> warningSigns(bool isAr) => isAr ? warningSignsAr : warningSignsEn;
  List<String> recommendedActions(bool isAr) =>
      isAr ? recommendedActionsAr : recommendedActionsEn;
  List<String> avoidActions(bool isAr) => isAr ? avoidActionsAr : avoidActionsEn;
  String? technicalDetails(bool isAr) =>
      isAr ? technicalDetailsAr : technicalDetailsEn;

  bool get isHighPriority =>
      severity == ThreatSeverity.critical || severity == ThreatSeverity.high;

  ThreatAlert copyWith({bool? isExpired}) => ThreatAlert(
        id: id,
        contentType: contentType,
        titleAr: titleAr,
        titleEn: titleEn,
        summaryAr: summaryAr,
        summaryEn: summaryEn,
        explanationAr: explanationAr,
        explanationEn: explanationEn,
        whyItMattersAr: whyItMattersAr,
        whyItMattersEn: whyItMattersEn,
        whoAffectedAr: whoAffectedAr,
        whoAffectedEn: whoAffectedEn,
        category: category,
        severity: severity,
        affectedPlatforms: affectedPlatforms,
        affectedProducts: affectedProducts,
        geographicRelevance: geographicRelevance,
        warningSignsAr: warningSignsAr,
        warningSignsEn: warningSignsEn,
        recommendedActionsAr: recommendedActionsAr,
        recommendedActionsEn: recommendedActionsEn,
        avoidActionsAr: avoidActionsAr,
        avoidActionsEn: avoidActionsEn,
        sourceOrg: sourceOrg,
        sourceUrl: sourceUrl,
        publishedAt: publishedAt,
        lastVerifiedAt: lastVerifiedAt,
        reviewExpiresAt: reviewExpiresAt,
        relatedLessonSlugs: relatedLessonSlugs,
        relatedChecklistIds: relatedChecklistIds,
        relatedCyberSosId: relatedCyberSosId,
        imageAsset: imageAsset,
        publicationStatus: publicationStatus,
        cveId: cveId,
        cvssNote: cvssNote,
        technicalDetailsAr: technicalDetailsAr,
        technicalDetailsEn: technicalDetailsEn,
        isExpired: isExpired ?? this.isExpired,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'contentType': contentType.id,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'summaryAr': summaryAr,
        'summaryEn': summaryEn,
        'explanationAr': explanationAr,
        'explanationEn': explanationEn,
        'whyItMattersAr': whyItMattersAr,
        'whyItMattersEn': whyItMattersEn,
        'whoAffectedAr': whoAffectedAr,
        'whoAffectedEn': whoAffectedEn,
        'category': category.id,
        'severity': severity.id,
        'affectedPlatforms': affectedPlatforms,
        'affectedProducts': affectedProducts,
        'geographicRelevance': geographicRelevance,
        'warningSignsAr': warningSignsAr,
        'warningSignsEn': warningSignsEn,
        'recommendedActionsAr': recommendedActionsAr,
        'recommendedActionsEn': recommendedActionsEn,
        'avoidActionsAr': avoidActionsAr,
        'avoidActionsEn': avoidActionsEn,
        'sourceOrg': sourceOrg,
        'sourceUrl': sourceUrl,
        'publishedAt': publishedAt.toUtc().toIso8601String(),
        'lastVerifiedAt': lastVerifiedAt.toUtc().toIso8601String(),
        'reviewExpiresAt': reviewExpiresAt.toUtc().toIso8601String(),
        'relatedLessonSlugs': relatedLessonSlugs,
        'relatedChecklistIds': relatedChecklistIds,
        'relatedCyberSosId': relatedCyberSosId,
        'imageAsset': imageAsset,
        'publicationStatus': publicationStatus.id,
        if (cveId != null) 'cveId': cveId,
        if (cvssNote != null) 'cvssNote': cvssNote,
        if (technicalDetailsAr != null) 'technicalDetailsAr': technicalDetailsAr,
        if (technicalDetailsEn != null) 'technicalDetailsEn': technicalDetailsEn,
      };
}

class ThreatManifest {
  const ThreatManifest({
    required this.schemaVersion,
    required this.manifestVersion,
    required this.generatedAt,
    required this.contentSha256,
    required this.alerts,
    this.isFromRemote = false,
  });

  final int schemaVersion;
  final int manifestVersion;
  final DateTime generatedAt;
  final String contentSha256;
  final List<ThreatAlert> alerts;
  final bool isFromRemote;
}

class RejectedAlertRecord {
  const RejectedAlertRecord({required this.id, required this.reason});

  final String id;
  final String reason;
}

class ThreatValidationResult {
  const ThreatValidationResult({
    this.manifest,
    this.rejected = const [],
    this.fatalError,
  });

  final ThreatManifest? manifest;
  final List<RejectedAlertRecord> rejected;
  final String? fatalError;

  bool get isValid => manifest != null && fatalError == null;
  bool get hasPartialRejections => isValid && rejected.isNotEmpty;
}

/// Evergreen Scam Watch educational entry.
class ScamWatchEntry {
  const ScamWatchEntry({
    required this.id,
    required this.category,
    required this.titleAr,
    required this.titleEn,
    required this.summaryAr,
    required this.summaryEn,
    required this.howItBeginsAr,
    required this.howItBeginsEn,
    required this.warningSignsAr,
    required this.warningSignsEn,
    required this.exampleAr,
    required this.exampleEn,
    required this.protectiveActionsAr,
    required this.protectiveActionsEn,
    required this.whatToAvoidAr,
    required this.whatToAvoidEn,
    required this.relatedLessonSlug,
    required this.relatedCyberSosId,
    required this.lastReviewedDate,
    this.sourceName,
    this.sourceUrl,
    this.imageAsset,
    this.isSensitiveSafetyEntry = false,
  });

  final String id;
  final ThreatCategory category;
  final String titleAr;
  final String titleEn;
  final String summaryAr;
  final String summaryEn;
  final String howItBeginsAr;
  final String howItBeginsEn;
  final List<String> warningSignsAr;
  final List<String> warningSignsEn;
  final String exampleAr;
  final String exampleEn;
  final List<String> protectiveActionsAr;
  final List<String> protectiveActionsEn;
  final List<String> whatToAvoidAr;
  final List<String> whatToAvoidEn;
  final String relatedLessonSlug;
  final String relatedCyberSosId;
  final String lastReviewedDate;
  final String? sourceName;
  final String? sourceUrl;
  final String? imageAsset;
  final bool isSensitiveSafetyEntry;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String summary(bool isAr) => isAr ? summaryAr : summaryEn;
  String howItBegins(bool isAr) => isAr ? howItBeginsAr : howItBeginsEn;
  List<String> warningSigns(bool isAr) => isAr ? warningSignsAr : warningSignsEn;
  String example(bool isAr) => isAr ? exampleAr : exampleEn;
  List<String> protectiveActions(bool isAr) =>
      isAr ? protectiveActionsAr : protectiveActionsEn;
  List<String> whatToAvoid(bool isAr) => isAr ? whatToAvoidAr : whatToAvoidEn;
}

class PlatformGuidanceSection {
  const PlatformGuidanceSection({
    required this.titleAr,
    required this.titleEn,
    required this.bulletsAr,
    required this.bulletsEn,
    required this.icon,
  });

  final String titleAr;
  final String titleEn;
  final List<String> bulletsAr;
  final List<String> bulletsEn;
  final IconData icon;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  List<String> bullets(bool isAr) => isAr ? bulletsAr : bulletsEn;
}

class SocialPlatformGuide {
  const SocialPlatformGuide({
    required this.id,
    required this.name,
    required this.monogram,
    required this.accentColor,
    required this.taglineAr,
    required this.taglineEn,
    required this.officialHelpUrl,
    required this.lastReviewedDate,
    required this.relatedLessonSlugs,
    required this.sections,
    this.importantNoteAr,
    this.importantNoteEn,
    this.iconAsset, // Reserved for future finalized licensed brand-mark library.
  });

  final String id;
  final String name;
  final String monogram;
  final Color accentColor;
  final String taglineAr;
  final String taglineEn;
  final String officialHelpUrl;
  final String lastReviewedDate;
  final List<String> relatedLessonSlugs;
  final List<PlatformGuidanceSection> sections;
  final String? importantNoteAr;
  final String? importantNoteEn;
  final String? iconAsset;

  String tagline(bool isAr) => isAr ? taglineAr : taglineEn;
  String? importantNote(bool isAr) => isAr ? importantNoteAr : importantNoteEn;
}

class WomensSafetyResource {
  const WomensSafetyResource({
    required this.id,
    required this.name,
    required this.eligibilityAr,
    required this.eligibilityEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.privacyNoteAr,
    required this.privacyNoteEn,
    required this.limitationAr,
    required this.limitationEn,
    required this.officialUrl,
  });

  final String id;
  final String name;
  final String eligibilityAr;
  final String eligibilityEn;
  final String descriptionAr;
  final String descriptionEn;
  final String privacyNoteAr;
  final String privacyNoteEn;
  final String limitationAr;
  final String limitationEn;
  final String officialUrl;

  String eligibility(bool isAr) => isAr ? eligibilityAr : eligibilityEn;
  String description(bool isAr) => isAr ? descriptionAr : descriptionEn;
  String privacyNote(bool isAr) => isAr ? privacyNoteAr : privacyNoteEn;
  String limitation(bool isAr) => isAr ? limitationAr : limitationEn;
}

/// Optional, reversible, strictly local personalization preferences.
class ThreatPersonalizationPrefs {
  const ThreatPersonalizationPrefs({
    this.selectedPlatforms = const {},
    this.selectedCategories = const {},
    this.deviceOs = 'all', // 'all', 'android', 'ios', 'desktop'
    this.interests = const {},
  });

  final Set<String> selectedPlatforms;
  final Set<String> selectedCategories;
  final String deviceOs;
  final Set<String> interests; // e.g., 'financial', 'jobs', 'privacy', 'social'

  bool get hasPreferences =>
      selectedPlatforms.isNotEmpty ||
      selectedCategories.isNotEmpty ||
      deviceOs != 'all' ||
      interests.isNotEmpty;

  ThreatPersonalizationPrefs copyWith({
    Set<String>? selectedPlatforms,
    Set<String>? selectedCategories,
    String? deviceOs,
    Set<String>? interests,
  }) =>
      ThreatPersonalizationPrefs(
        selectedPlatforms: selectedPlatforms ?? this.selectedPlatforms,
        selectedCategories: selectedCategories ?? this.selectedCategories,
        deviceOs: deviceOs ?? this.deviceOs,
        interests: interests ?? this.interests,
      );

  Map<String, dynamic> toJson() => {
        'selectedPlatforms': selectedPlatforms.toList()..sort(),
        'selectedCategories': selectedCategories.toList()..sort(),
        'deviceOs': deviceOs,
        'interests': interests.toList()..sort(),
      };

  static ThreatPersonalizationPrefs fromJson(Map<String, dynamic> json) {
    return ThreatPersonalizationPrefs(
      selectedPlatforms:
          (json['selectedPlatforms'] as List? ?? const []).map((e) => e.toString()).toSet(),
      selectedCategories:
          (json['selectedCategories'] as List? ?? const []).map((e) => e.toString()).toSet(),
      deviceOs: (json['deviceOs'] as String?) ?? 'all',
      interests:
          (json['interests'] as List? ?? const []).map((e) => e.toString()).toSet(),
    );
  }
}

/// Local in-app Security Notification Center preferences.
class SecurityNotificationPrefs {
  const SecurityNotificationPrefs({
    this.enabled = true,
    this.importantOnly = false,
    this.enabledCategories = const {},
    this.enabledPlatforms = const {},
    this.cadence = NotificationCadence.weekly,
    this.quietHoursEnabled = true,
    this.quietStartHour = 22,
    this.quietEndHour = 7,
  });

  final bool enabled;
  final bool importantOnly;
  final Set<String> enabledCategories; // empty = all
  final Set<String> enabledPlatforms; // empty = all
  final NotificationCadence cadence;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;

  SecurityNotificationPrefs copyWith({
    bool? enabled,
    bool? importantOnly,
    Set<String>? enabledCategories,
    Set<String>? enabledPlatforms,
    NotificationCadence? cadence,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
  }) =>
      SecurityNotificationPrefs(
        enabled: enabled ?? this.enabled,
        importantOnly: importantOnly ?? this.importantOnly,
        enabledCategories: enabledCategories ?? this.enabledCategories,
        enabledPlatforms: enabledPlatforms ?? this.enabledPlatforms,
        cadence: cadence ?? this.cadence,
        quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
        quietStartHour: quietStartHour ?? this.quietStartHour,
        quietEndHour: quietEndHour ?? this.quietEndHour,
      );

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'importantOnly': importantOnly,
        'enabledCategories': enabledCategories.toList()..sort(),
        'enabledPlatforms': enabledPlatforms.toList()..sort(),
        'cadence': cadence.id,
        'quietHoursEnabled': quietHoursEnabled,
        'quietStartHour': quietStartHour,
        'quietEndHour': quietEndHour,
      };

  static SecurityNotificationPrefs fromJson(Map<String, dynamic> json) {
    return SecurityNotificationPrefs(
      enabled: json['enabled'] as bool? ?? true,
      importantOnly: json['importantOnly'] as bool? ?? false,
      enabledCategories:
          (json['enabledCategories'] as List? ?? const []).map((e) => e.toString()).toSet(),
      enabledPlatforms:
          (json['enabledPlatforms'] as List? ?? const []).map((e) => e.toString()).toSet(),
      cadence: NotificationCadence.fromId(json['cadence'] as String?),
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? true,
      quietStartHour: (json['quietStartHour'] as num?)?.toInt().clamp(0, 23) ?? 22,
      quietEndHour: (json['quietEndHour'] as num?)?.toInt().clamp(0, 23) ?? 7,
    );
  }
}
