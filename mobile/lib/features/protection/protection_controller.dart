import 'package:flutter/foundation.dart';

import '../../data/models/bundle_models.dart';
import '../../state/app_controller.dart';
import 'cyber_sos_catalog.dart';
import 'protection_checklist_catalog.dart';
import 'protection_models.dart';
import 'protection_repository.dart';

/// State manager for Phase 3 (Protection Center, Digital Safety Checklist,
/// My Security Score, and Cyber SOS).
///
/// Offline-first, zero Gemini dependency, zero logging of sensitive fields,
/// zero interference with Phase 1 (`AppController`) or Phase 2 (`GamificationController`).
class ProtectionController extends ChangeNotifier {
  ProtectionController({
    required this.appController,
    ProtectionRepository? repository,
    SecurityScoreConfig? scoreConfig,
    DateTime Function()? now,
  })  : _repository = repository ?? ProtectionRepository(),
        scoreConfig = scoreConfig ?? const SecurityScoreConfig(),
        _now = now ?? DateTime.now;

  final AppController appController;
  final ProtectionRepository _repository;
  final SecurityScoreConfig scoreConfig;
  final DateTime Function() _now;

  bool _initialized = false;
  Map<String, UserChecklistProgress> _progress = {};
  List<SecurityScoreHistoryEntry> _scoreHistory = [];
  TrustedContactConfiguration _trustedContact = const TrustedContactConfiguration();
  List<IncidentSession> _incidentSessions = [];
  SecurityScore? _cachedScore;

  bool get isInitialized => _initialized;
  TrustedContactConfiguration get trustedContact => _trustedContact;
  List<IncidentSession> get incidentSessions => List.unmodifiable(_incidentSessions);
  SecurityScoreHistory get scoreHistory =>
      SecurityScoreHistory(entries: List.unmodifiable(_scoreHistory));

  Future<void> init() async {
    final snapshot = await _repository.load();
    _progress = Map<String, UserChecklistProgress>.from(snapshot.checklistProgress);
    _scoreHistory = List<SecurityScoreHistoryEntry>.from(snapshot.scoreHistory);
    _trustedContact = snapshot.trustedContact;
    _incidentSessions = List<IncidentSession>.from(snapshot.incidentSessions);
    _cachedScore = null;
    _initialized = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Digital Safety Checklist
  // ---------------------------------------------------------------------------

  ChecklistItemStatus statusOf(String itemId) =>
      _progress[itemId]?.status ?? ChecklistItemStatus.unassessed;

  DateTime? lastUpdatedOf(String itemId) => _progress[itemId]?.updatedAt;

  ChecklistSummaryStats statsForItems(List<SecurityChecklistItem> items) {
    var completed = 0;
    var needsReview = 0;
    var notCompleted = 0;
    var unassessed = 0;
    var notApplicable = 0;
    for (final item in items) {
      switch (statusOf(item.id)) {
        case ChecklistItemStatus.completed:
          completed++;
        case ChecklistItemStatus.needsReview:
          needsReview++;
        case ChecklistItemStatus.notCompleted:
          notCompleted++;
        case ChecklistItemStatus.unassessed:
          unassessed++;
        case ChecklistItemStatus.notApplicable:
          notApplicable++;
      }
    }
    return ChecklistSummaryStats(
      completed: completed,
      needsReview: needsReview,
      notCompleted: notCompleted,
      unassessed: unassessed,
      notApplicable: notApplicable,
    );
  }

  ChecklistSummaryStats get overallChecklistStats =>
      statsForItems(DigitalSafetyChecklistCatalog.all);

  ChecklistSummaryStats categoryChecklistStats(ProtectionCategoryId id) =>
      statsForItems(DigitalSafetyChecklistCatalog.byCategory(id));

  SecuritySection? sectionForSlug(String slug) =>
      appController.bundle.sectionBySlug(slug);

  Future<void> setItemStatus(String itemId, ChecklistItemStatus status) async {
    if (DigitalSafetyChecklistCatalog.byId(itemId) == null) return;
    final previous = statusOf(itemId);
    if (previous == status) return;

    final prevOverall = securityScore.overall;
    final now = _now();
    _progress[itemId] = UserChecklistProgress(
      itemId: itemId,
      status: status,
      updatedAt: now,
    );
    _cachedScore = null;

    final nextScore = securityScore;
    final historyChanged =
        _scoreHistory.isEmpty || nextScore.overall != prevOverall;
    if (historyChanged) {
      _scoreHistory.insert(
        0,
        SecurityScoreHistoryEntry(
          score: nextScore.overall,
          completedItems: nextScore.overallStats.completed,
          applicableItems: nextScore.overallStats.applicable,
          timestamp: now,
        ),
      );
      if (_scoreHistory.length > ProtectionRepository.maxHistoryEntries) {
        _scoreHistory = _scoreHistory.take(ProtectionRepository.maxHistoryEntries).toList();
      }
    }

    notifyListeners();
    await _repository.saveChecklist(_progress);
    if (historyChanged) {
      await _repository.saveScoreHistory(_scoreHistory);
    }
  }

  /// Clears checklist answers so the user can reassess fresh while preserving
  /// past score history.
  Future<void> resetChecklistForReassessment() async {
    _progress = {};
    _cachedScore = null;
    notifyListeners();
    await _repository.saveChecklist(_progress);
  }

  // ---------------------------------------------------------------------------
  // My Security Score (transparent 0–100 self-assessment)
  // ---------------------------------------------------------------------------

  SecurityScore get securityScore => _cachedScore ??= _computeScore();

  SecurityScore _computeScore() {
    final breakdowns = <CategoryScoreBreakdown>[];
    var weightedSum = 0.0;
    var activeWeightTotal = 0.0;

    final recommendations = <SecurityRecommendation>[];

    for (final category in ProtectionCategoriesCatalog.all) {
      final items = DigitalSafetyChecklistCatalog.byCategory(category.id);
      final stats = statsForItems(items);
      final weight = scoreConfig.weightOf(category.id);

      var categoryCredit = 0.0;
      for (final item in items) {
        final st = statusOf(item.id);
        if (st == ChecklistItemStatus.notApplicable) continue;
        categoryCredit += scoreConfig.creditFor(st);
      }

      final categoryScore = stats.applicable == 0
          ? 0
          : ((categoryCredit / stats.applicable) * 100).round().clamp(0, 100);

      if (stats.applicable > 0 && weight > 0) {
        weightedSum += categoryScore * weight;
        activeWeightTotal += weight;
      }

      breakdowns.add(
        CategoryScoreBreakdown(
          category: category,
          weight: weight,
          score: categoryScore,
          stats: stats,
        ),
      );
    }

    final overall = activeWeightTotal <= 0
        ? 0
        : (weightedSum / activeWeightTotal).round().clamp(0, 100);

    // Estimate potential score gain per incomplete/unassessed/review item.
    for (final breakdown in breakdowns) {
      final applicable = breakdown.stats.applicable;
      if (applicable <= 0 || activeWeightTotal <= 0) continue;
      final items = DigitalSafetyChecklistCatalog.byCategory(breakdown.category.id);
      for (final item in items) {
        final st = statusOf(item.id);
        if (st == ChecklistItemStatus.completed ||
            st == ChecklistItemStatus.notApplicable) {
          continue;
        }
        final missingCredit =
            (scoreConfig.completedCredit - scoreConfig.creditFor(st)).clamp(0.0, 1.0);
        final rawGain =
            (missingCredit / applicable) * 100.0 * (breakdown.weight / activeWeightTotal);
        recommendations.add(
          SecurityRecommendation(
            item: item,
            category: breakdown.category,
            status: st,
            estimatedScoreGain: rawGain.round().clamp(1, 25),
          ),
        );
      }
    }

    recommendations.sort((a, b) {
      int priority(ChecklistItemStatus st) => switch (st) {
            ChecklistItemStatus.notCompleted => 0,
            ChecklistItemStatus.needsReview => 1,
            ChecklistItemStatus.unassessed => 2,
            _ => 3,
          };
      final pCmp = priority(a.status).compareTo(priority(b.status));
      if (pCmp != 0) return pCmp;
      return b.estimatedScoreGain.compareTo(a.estimatedScoreGain);
    });

    final strengths = breakdowns.where((b) => b.isStrong).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    final weaknesses = breakdowns.where((b) => b.needsFocus).toList()
      ..sort((a, b) => a.score.compareTo(b.score));

    return SecurityScore(
      overall: overall,
      categories: breakdowns,
      strengths: strengths,
      weaknesses: weaknesses,
      recommendations: recommendations,
      calculatedAt: _now(),
      overallStats: overallChecklistStats,
    );
  }

  // ---------------------------------------------------------------------------
  // Cyber SOS — Trusted Contact & Encrypted Incident Sessions
  // ---------------------------------------------------------------------------

  Future<void> saveTrustedContact(TrustedContactConfiguration config) async {
    _trustedContact = config;
    notifyListeners();
    await _repository.saveTrustedContact(config);
  }

  Future<void> deleteTrustedContact() async {
    _trustedContact = const TrustedContactConfiguration();
    notifyListeners();
    await _repository.deleteTrustedContact();
  }

  IncidentSession? activeSessionFor(String categoryId) {
    for (final s in _incidentSessions) {
      if (s.categoryId == categoryId) return s;
    }
    return null;
  }

  Future<IncidentSession> startOrResumeSession(String categoryId) async {
    final existing = activeSessionFor(categoryId);
    if (existing != null) return existing;

    final now = _now();
    final session = IncidentSession(
      id: 'inc_${categoryId}_${now.microsecondsSinceEpoch}',
      categoryId: categoryId,
      startedAt: now,
      updatedAt: now,
    );
    _incidentSessions.insert(0, session);
    if (_incidentSessions.length > ProtectionRepository.maxIncidentSessions) {
      _incidentSessions =
          _incidentSessions.take(ProtectionRepository.maxIncidentSessions).toList();
    }
    notifyListeners();
    await _repository.saveIncidentSessions(_incidentSessions);
    return session;
  }

  Future<void> toggleSessionStep(String sessionId, String stepId) async {
    final idx = _incidentSessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final current = _incidentSessions[idx];
    final nextSteps = Set<String>.from(current.completedStepIds);
    if (!nextSteps.remove(stepId)) {
      nextSteps.add(stepId);
    }
    _incidentSessions[idx] = current.copyWith(
      updatedAt: _now(),
      completedStepIds: nextSteps,
    );
    notifyListeners();
    await _repository.saveIncidentSessions(_incidentSessions);
  }

  Future<void> setImmediateSafetyConfirmed(String sessionId, bool value) async {
    final idx = _incidentSessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    _incidentSessions[idx] = _incidentSessions[idx].copyWith(
      updatedAt: _now(),
      immediateSafetyConfirmed: value,
    );
    notifyListeners();
    await _repository.saveIncidentSessions(_incidentSessions);
  }

  Future<void> updateSessionNote(String sessionId, String note) async {
    final idx = _incidentSessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    _incidentSessions[idx] = _incidentSessions[idx].copyWith(
      updatedAt: _now(),
      privateNote: note.trim(),
    );
    notifyListeners();
    await _repository.saveIncidentSessions(_incidentSessions);
  }

  Future<void> deleteIncidentSession(String sessionId) async {
    _incidentSessions.removeWhere((s) => s.id == sessionId);
    notifyListeners();
    await _repository.saveIncidentSessions(_incidentSessions);
  }

  /// Permanently removes all locally saved incident sessions and notes.
  /// Does NOT affect device/OS call history or external apps.
  Future<void> deleteAllIncidentData() async {
    _incidentSessions = [];
    notifyListeners();
    await _repository.deleteAllIncidentSessions();
  }

  /// Builds a calm, privacy-respecting SOS message for explicit user preview.
  /// Never includes private incident notes, passwords, or sensitive details.
  String buildPreparedSosMessage({
    required bool isAr,
    IncidentCategory? category,
  }) {
    final custom = _trustedContact.customMessage.trim();
    if (custom.isNotEmpty) return custom;

    final userName = appController.displayName.trim();
    final topic = category ?? CyberSosCatalog.all.first;
    if (isAr) {
      final who = userName.isNotEmpty ? ' ($userName)' : '';
      return category != null
          ? 'مرحباً، أنا$who أواجه موقفاً رقمياً طارئاً يتعلق بـ "${topic.titleAr}" وأحتاج دعمك وتواصلك معي في أقرب وقت.'
          : 'مرحباً، أنا$who أواجه موقفاً رقمياً طارئاً وأحتاج دعمك وتواصلك معي في أقرب وقت.';
    }
    final who = userName.isNotEmpty ? ' ($userName)' : '';
    return category != null
        ? 'Hi, this is$who. I am dealing with an urgent digital safety issue (${topic.titleEn}) and could really use your support. Please reach out when you can.'
        : 'Hi, this is$who. I am dealing with an urgent digital safety issue and could really use your support. Please reach out when you can.';
  }
}
