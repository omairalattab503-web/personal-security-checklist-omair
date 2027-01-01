import 'package:flutter/material.dart';

/// The six core personal protection categories used by the Digital Safety
/// Checklist and My Security Score (transparent educational self-assessment).
enum ProtectionCategoryId {
  accountSecurity,
  deviceProtection,
  privacyProtection,
  socialMediaSafety,
  backupRecovery,
  safeCommunication;

  static ProtectionCategoryId fromWire(String? raw) {
    for (final id in ProtectionCategoryId.values) {
      if (id.name == raw) return id;
    }
    return ProtectionCategoryId.accountSecurity;
  }
}

class ProtectionCategory {
  const ProtectionCategory({
    required this.id,
    required this.order,
    required this.defaultWeight,
    required this.icon,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.linkedSectionSlugs,
  });

  final ProtectionCategoryId id;
  final int order;
  final int defaultWeight;
  final IconData icon;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final List<String> linkedSectionSlugs;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String description(bool isAr) => isAr ? descriptionAr : descriptionEn;
}

/// Explicit user-confirmed status for a personal digital safety checklist item.
enum ChecklistItemStatus {
  unassessed,
  completed,
  notCompleted,
  needsReview,
  notApplicable;

  bool get needsAttention =>
      this == ChecklistItemStatus.notCompleted ||
      this == ChecklistItemStatus.needsReview;

  static ChecklistItemStatus fromWire(String? raw) {
    for (final s in ChecklistItemStatus.values) {
      if (s.name == raw) return s;
    }
    return ChecklistItemStatus.unassessed;
  }
}

class SecurityChecklistItem {
  const SecurityChecklistItem({
    required this.id,
    required this.categoryId,
    required this.titleAr,
    required this.titleEn,
    required this.explanationAr,
    required this.explanationEn,
    required this.importanceAr,
    required this.importanceEn,
    required this.instructionsAr,
    required this.instructionsEn,
    required this.linkedSectionSlug,
  });

  final String id;
  final ProtectionCategoryId categoryId;
  final String titleAr;
  final String titleEn;
  final String explanationAr;
  final String explanationEn;
  final String importanceAr;
  final String importanceEn;
  final List<String> instructionsAr;
  final List<String> instructionsEn;
  final String linkedSectionSlug;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String explanation(bool isAr) => isAr ? explanationAr : explanationEn;
  String importance(bool isAr) => isAr ? importanceAr : importanceEn;
  List<String> instructions(bool isAr) => isAr ? instructionsAr : instructionsEn;
}

class UserChecklistProgress {
  const UserChecklistProgress({
    required this.itemId,
    required this.status,
    required this.updatedAt,
  });

  final String itemId;
  final ChecklistItemStatus status;
  final DateTime updatedAt;

  factory UserChecklistProgress.fromJson(Map<String, dynamic> json) =>
      UserChecklistProgress(
        itemId: (json['itemId'] ?? '').toString(),
        status: ChecklistItemStatus.fromWire(json['status']?.toString()),
        updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'status': status.name,
        'updatedAt': updatedAt.toIso8601String(),
      };
}

/// Configurable weights and multipliers for the transparent 0–100 self-assessment score.
class SecurityScoreConfig {
  const SecurityScoreConfig({
    this.weights = defaultWeights,
    this.completedCredit = 1.0,
    this.needsReviewCredit = 0.4,
    this.notCompletedCredit = 0.0,
    this.unassessedCredit = 0.0,
  });

  static const Map<ProtectionCategoryId, int> defaultWeights = {
    ProtectionCategoryId.accountSecurity: 25,
    ProtectionCategoryId.deviceProtection: 20,
    ProtectionCategoryId.privacyProtection: 20,
    ProtectionCategoryId.socialMediaSafety: 15,
    ProtectionCategoryId.backupRecovery: 10,
    ProtectionCategoryId.safeCommunication: 10,
  };

  final Map<ProtectionCategoryId, int> weights;
  final double completedCredit;
  final double needsReviewCredit;
  final double notCompletedCredit;
  final double unassessedCredit;

  int weightOf(ProtectionCategoryId id) => weights[id] ?? 0;

  double creditFor(ChecklistItemStatus status) => switch (status) {
        ChecklistItemStatus.completed => completedCredit,
        ChecklistItemStatus.needsReview => needsReviewCredit,
        ChecklistItemStatus.notCompleted => notCompletedCredit,
        ChecklistItemStatus.unassessed => unassessedCredit,
        ChecklistItemStatus.notApplicable => 0.0,
      };
}

class ChecklistSummaryStats {
  const ChecklistSummaryStats({
    required this.completed,
    required this.needsReview,
    required this.notCompleted,
    required this.unassessed,
    required this.notApplicable,
  });

  final int completed;
  final int needsReview;
  final int notCompleted;
  final int unassessed;
  final int notApplicable;

  int get total => completed + needsReview + notCompleted + unassessed + notApplicable;
  int get applicable => total - notApplicable;
  int get needsAttention => needsReview + notCompleted;
  int get assessed => completed + needsReview + notCompleted;
  int get completionPercent =>
      applicable == 0 ? 0 : ((completed / applicable) * 100).round().clamp(0, 100);
}

class CategoryScoreBreakdown {
  const CategoryScoreBreakdown({
    required this.category,
    required this.weight,
    required this.score,
    required this.stats,
  });

  final ProtectionCategory category;
  final int weight;
  final int score; // 0..100 for this category
  final ChecklistSummaryStats stats;

  bool get isAssessed => stats.assessed > 0;
  bool get isStrong => stats.applicable > 0 && score >= 75;
  bool get needsFocus => stats.applicable > 0 && score < 60;
}

class SecurityRecommendation {
  const SecurityRecommendation({
    required this.item,
    required this.category,
    required this.status,
    required this.estimatedScoreGain,
  });

  final SecurityChecklistItem item;
  final ProtectionCategory category;
  final ChecklistItemStatus status;
  final int estimatedScoreGain;
}

class SecurityScore {
  const SecurityScore({
    required this.overall,
    required this.categories,
    required this.strengths,
    required this.weaknesses,
    required this.recommendations,
    required this.calculatedAt,
    required this.overallStats,
  });

  final int overall; // 0..100
  final List<CategoryScoreBreakdown> categories;
  final List<CategoryScoreBreakdown> strengths;
  final List<CategoryScoreBreakdown> weaknesses;
  final List<SecurityRecommendation> recommendations;
  final DateTime calculatedAt;
  final ChecklistSummaryStats overallStats;
}

class SecurityScoreHistoryEntry {
  const SecurityScoreHistoryEntry({
    required this.score,
    required this.completedItems,
    required this.applicableItems,
    required this.timestamp,
  });

  final int score;
  final int completedItems;
  final int applicableItems;
  final DateTime timestamp;

  factory SecurityScoreHistoryEntry.fromJson(Map<String, dynamic> json) =>
      SecurityScoreHistoryEntry(
        score: (json['score'] is int ? json['score'] as int : 0).clamp(0, 100),
        completedItems: json['completedItems'] is int ? json['completedItems'] as int : 0,
        applicableItems: json['applicableItems'] is int ? json['applicableItems'] as int : 0,
        timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  Map<String, dynamic> toJson() => {
        'score': score,
        'completedItems': completedItems,
        'applicableItems': applicableItems,
        'timestamp': timestamp.toIso8601String(),
      };
}

class SecurityScoreHistory {
  const SecurityScoreHistory({required this.entries});

  final List<SecurityScoreHistoryEntry> entries;

  SecurityScoreHistoryEntry? get latest => entries.isEmpty ? null : entries.first;
  SecurityScoreHistoryEntry? get previous => entries.length < 2 ? null : entries[1];
  int? get deltaFromPrevious =>
      (latest == null || previous == null) ? null : latest!.score - previous!.score;
}

// ---------------------------------------------------------------------------
// Cyber SOS Models
// ---------------------------------------------------------------------------

enum IncidentPhase {
  immediateSafety,
  doFirst,
  avoid,
  preserveEvidence,
  recovery,
  reporting,
  prevention;

  bool get isCheckable =>
      this == IncidentPhase.doFirst ||
      this == IncidentPhase.preserveEvidence ||
      this == IncidentPhase.recovery ||
      this == IncidentPhase.prevention;
}

class IncidentResponseStep {
  const IncidentResponseStep({
    required this.id,
    required this.phase,
    required this.titleAr,
    required this.titleEn,
    required this.detailAr,
    required this.detailEn,
  });

  final String id;
  final IncidentPhase phase;
  final String titleAr;
  final String titleEn;
  final String detailAr;
  final String detailEn;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String detail(bool isAr) => isAr ? detailAr : detailEn;
}

class IncidentRecoveryLink {
  const IncidentRecoveryLink({
    required this.labelAr,
    required this.labelEn,
    required this.url,
    this.requiresInternet = true,
  });

  final String labelAr;
  final String labelEn;
  final String url;
  final bool requiresInternet;

  String label(bool isAr) => isAr ? labelAr : labelEn;
}

class IncidentCategory {
  const IncidentCategory({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.summaryAr,
    required this.summaryEn,
    required this.icon,
    required this.steps,
    required this.recoveryLinks,
    this.isBlackmailCategory = false,
    this.hasMinorSafetyNotice = false,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String summaryAr;
  final String summaryEn;
  final IconData icon;
  final List<IncidentResponseStep> steps;
  final List<IncidentRecoveryLink> recoveryLinks;
  final bool isBlackmailCategory;
  final bool hasMinorSafetyNotice;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String subtitle(bool isAr) => isAr ? subtitleAr : subtitleEn;
  String summary(bool isAr) => isAr ? summaryAr : summaryEn;

  List<IncidentResponseStep> stepsInPhase(IncidentPhase phase) =>
      steps.where((s) => s.phase == phase).toList();

  List<IncidentResponseStep> get checkableSteps =>
      steps.where((s) => s.phase.isCheckable).toList();
}

/// Encrypted local record of an active incident response workflow.
/// Never stores passwords, private images, or cloud identifiers.
class IncidentSession {
  const IncidentSession({
    required this.id,
    required this.categoryId,
    required this.startedAt,
    required this.updatedAt,
    this.immediateSafetyConfirmed = false,
    this.completedStepIds = const {},
    this.privateNote = '',
  });

  final String id;
  final String categoryId;
  final DateTime startedAt;
  final DateTime updatedAt;
  final bool immediateSafetyConfirmed;
  final Set<String> completedStepIds;
  final String privateNote;

  IncidentSession copyWith({
    DateTime? updatedAt,
    bool? immediateSafetyConfirmed,
    Set<String>? completedStepIds,
    String? privateNote,
  }) =>
      IncidentSession(
        id: id,
        categoryId: categoryId,
        startedAt: startedAt,
        updatedAt: updatedAt ?? this.updatedAt,
        immediateSafetyConfirmed:
            immediateSafetyConfirmed ?? this.immediateSafetyConfirmed,
        completedStepIds: completedStepIds ?? this.completedStepIds,
        privateNote: privateNote ?? this.privateNote,
      );

  factory IncidentSession.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['completedStepIds'];
    final steps = <String>{};
    if (rawSteps is List) {
      for (final s in rawSteps) {
        final str = s?.toString() ?? '';
        if (str.isNotEmpty) steps.add(str);
      }
    }
    return IncidentSession(
      id: (json['id'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? '').toString(),
      startedAt: DateTime.tryParse((json['startedAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      immediateSafetyConfirmed: json['immediateSafetyConfirmed'] == true,
      completedStepIds: steps,
      privateNote: (json['privateNote'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'startedAt': startedAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'immediateSafetyConfirmed': immediateSafetyConfirmed,
        'completedStepIds': completedStepIds.toList()..sort(),
        'privateNote': privateNote,
      };
}

/// Verified country/region presets with widely established national emergency
/// numbers. Defaults to `CUSTOM` with an empty string so no emergency number
/// is ever assumed or invented.
class VerifiedCountryPreset {
  const VerifiedCountryPreset({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.emergencyNumber,
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final String emergencyNumber;

  String name(bool isAr) => isAr ? nameAr : nameEn;

  static const String customCode = 'CUSTOM';

  static const List<VerifiedCountryPreset> presets = [
    VerifiedCountryPreset(
      code: customCode,
      nameAr: 'دولة أخرى / إدخال يدوي',
      nameEn: 'Other / Manual entry',
      emergencyNumber: '',
    ),
    VerifiedCountryPreset(
      code: 'SA',
      nameAr: 'المملكة العربية السعودية',
      nameEn: 'Saudi Arabia',
      emergencyNumber: '911',
    ),
    VerifiedCountryPreset(
      code: 'AE',
      nameAr: 'الإمارات العربية المتحدة',
      nameEn: 'United Arab Emirates',
      emergencyNumber: '999',
    ),
    VerifiedCountryPreset(
      code: 'EG',
      nameAr: 'مصر',
      nameEn: 'Egypt',
      emergencyNumber: '122',
    ),
    VerifiedCountryPreset(
      code: 'JO',
      nameAr: 'الأردن',
      nameEn: 'Jordan',
      emergencyNumber: '911',
    ),
    VerifiedCountryPreset(
      code: 'KW',
      nameAr: 'الكويت',
      nameEn: 'Kuwait',
      emergencyNumber: '112',
    ),
    VerifiedCountryPreset(
      code: 'QA',
      nameAr: 'قطر',
      nameEn: 'Qatar',
      emergencyNumber: '999',
    ),
    VerifiedCountryPreset(
      code: 'EU',
      nameAr: 'الاتحاد الأوروبي (عام)',
      nameEn: 'European Union',
      emergencyNumber: '112',
    ),
    VerifiedCountryPreset(
      code: 'US',
      nameAr: 'الولايات المتحدة / كندا',
      nameEn: 'United States / Canada',
      emergencyNumber: '911',
    ),
  ];

  static VerifiedCountryPreset byCode(String code) {
    for (final p in presets) {
      if (p.code == code) return p;
    }
    return presets.first;
  }
}

/// User-configured emergency contact stored encrypted in `flutter_secure_storage`.
class TrustedContactConfiguration {
  const TrustedContactConfiguration({
    this.contactName = '',
    this.contactPhone = '',
    this.countryCode = VerifiedCountryPreset.customCode,
    this.localEmergencyNumber = '',
    this.customMessage = '',
  });

  final String contactName;
  final String contactPhone;
  final String countryCode;
  final String localEmergencyNumber;
  final String customMessage;

  bool get hasTrustedContact => contactPhone.trim().isNotEmpty;
  bool get hasEmergencyNumber => localEmergencyNumber.trim().isNotEmpty;
  bool get isConfigured => hasTrustedContact || hasEmergencyNumber;

  factory TrustedContactConfiguration.fromJson(Map<String, dynamic> json) =>
      TrustedContactConfiguration(
        contactName: (json['contactName'] ?? '').toString(),
        contactPhone: (json['contactPhone'] ?? '').toString(),
        countryCode: (json['countryCode'] ?? VerifiedCountryPreset.customCode).toString(),
        localEmergencyNumber: (json['localEmergencyNumber'] ?? '').toString(),
        customMessage: (json['customMessage'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'contactName': contactName.trim(),
        'contactPhone': contactPhone.trim(),
        'countryCode': countryCode.trim().isEmpty
            ? VerifiedCountryPreset.customCode
            : countryCode.trim(),
        'localEmergencyNumber': localEmergencyNumber.trim(),
        'customMessage': customMessage.trim(),
      };
}
