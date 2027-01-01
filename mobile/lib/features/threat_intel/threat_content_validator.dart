import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../basirah/basirah_privacy_guard.dart';
import 'threat_intel_models.dart';
import 'threat_source_registry.dart';

/// Strict validator and sanitizer for untrusted Phase 5 remote/bundled manifests.
///
/// Guarantees:
/// - Schema version & monotonic rollback protection.
/// - Bounded item count (`maxItems`).
/// - Optional canonical SHA-256 integrity verification.
/// - Rejects `draft` items, duplicate IDs, untrusted URLs, unsafe schemes,
///   invalid dates, or future publication timestamps (>24h).
/// - Strips HTML, scripts, styles, and control characters from all text fields.
class ThreatContentValidator {
  const ThreatContentValidator._();

  static const int supportedSchemaVersion = 1;
  static const int maxItems = 100;
  static const Duration maxClockSkew = Duration(hours: 24);

  /// Computes a deterministic SHA-256 over the canonical sorted-key JSON encoding
  /// of `alerts`, matching Python `json.dumps(..., sort_keys=True, separators=(',', ':'), ensure_ascii=False)`.
  static String computeAlertsSha256(List<dynamic> rawAlerts) {
    final canonical = _canonicalJson(rawAlerts);
    return sha256.convert(utf8.encode(canonical)).toString().toLowerCase();
  }

  static String _canonicalJson(dynamic value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      final buf = StringBuffer('{');
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) buf.write(',');
        final k = keys[i];
        buf.write(jsonEncode(k));
        buf.write(':');
        buf.write(_canonicalJson(value[k]));
      }
      buf.write('}');
      return buf.toString();
    }
    if (value is List) {
      final buf = StringBuffer('[');
      for (var i = 0; i < value.length; i++) {
        if (i > 0) buf.write(',');
        buf.write(_canonicalJson(value[i]));
      }
      buf.write(']');
      return buf.toString();
    }
    return jsonEncode(value);
  }

  static ThreatValidationResult validateManifestJson(
    String rawJson, {
    int minManifestVersion = 0,
    bool isFromRemote = false,
    DateTime? now,
    bool verifyIntegrityHash = true,
  }) {
    final clock = (now ?? DateTime.now()).toUtc();
    dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      return const ThreatValidationResult(fatalError: 'invalid_json');
    }
    if (decoded is! Map<String, dynamic>) {
      return const ThreatValidationResult(fatalError: 'root_not_object');
    }

    final schemaVersion = (decoded['schemaVersion'] as num?)?.toInt();
    if (schemaVersion != supportedSchemaVersion) {
      return const ThreatValidationResult(fatalError: 'unsupported_schema_version');
    }

    final manifestVersion = (decoded['manifestVersion'] as num?)?.toInt();
    if (manifestVersion == null || manifestVersion < 1) {
      return const ThreatValidationResult(fatalError: 'invalid_manifest_version');
    }

    // Rollback protection against older manifest versions.
    if (isFromRemote && minManifestVersion > 0 && manifestVersion < minManifestVersion) {
      return const ThreatValidationResult(fatalError: 'manifest_rollback_rejected');
    }

    final generatedAtRaw = decoded['generatedAt']?.toString() ?? '';
    final generatedAt = DateTime.tryParse(generatedAtRaw)?.toUtc();
    if (generatedAt == null) {
      return const ThreatValidationResult(fatalError: 'invalid_generated_at');
    }

    final rawAlerts = decoded['alerts'];
    if (rawAlerts is! List) {
      return const ThreatValidationResult(fatalError: 'alerts_not_list');
    }
    if (rawAlerts.length > maxItems) {
      return const ThreatValidationResult(fatalError: 'too_many_items');
    }

    final expectedHash = (decoded['contentSha256']?.toString() ?? '').trim().toLowerCase();
    if (verifyIntegrityHash && expectedHash.isNotEmpty) {
      final actualHash = computeAlertsSha256(rawAlerts);
      if (actualHash != expectedHash) {
        return const ThreatValidationResult(fatalError: 'integrity_hash_mismatch');
      }
    }

    final seenIds = <String>{};
    final validAlerts = <ThreatAlert>[];
    final rejected = <RejectedAlertRecord>[];

    for (var i = 0; i < rawAlerts.length; i++) {
      final entry = rawAlerts[i];
      if (entry is! Map<String, dynamic>) {
        rejected.add(RejectedAlertRecord(id: 'index_$i', reason: 'not_object'));
        continue;
      }
      final result = _validateAlert(entry, seenIds: seenIds, now: clock);
      if (result.$1 != null) {
        validAlerts.add(result.$1!);
        seenIds.add(result.$1!.id);
      } else {
        final rawId = (entry['id'] ?? 'index_$i').toString();
        rejected.add(RejectedAlertRecord(id: _clean(rawId), reason: result.$2 ?? 'invalid'));
      }
    }

    if (validAlerts.isEmpty && rawAlerts.isNotEmpty) {
      return ThreatValidationResult(
        rejected: rejected,
        fatalError: 'all_items_rejected',
      );
    }

    return ThreatValidationResult(
      manifest: ThreatManifest(
        schemaVersion: schemaVersion!,
        manifestVersion: manifestVersion,
        generatedAt: generatedAt,
        contentSha256: expectedHash,
        alerts: validAlerts,
        isFromRemote: isFromRemote,
      ),
      rejected: rejected,
    );
  }

  static (ThreatAlert?, String?) _validateAlert(
    Map<String, dynamic> map, {
    required Set<String> seenIds,
    required DateTime now,
  }) {
    final id = _clean(map['id']);
    if (id.isEmpty || id.length > 96 || !RegExp(r'^[a-zA-Z0-9_\-]+$').hasMatch(id)) {
      return (null, 'invalid_id');
    }
    if (seenIds.contains(id)) {
      return (null, 'duplicate_id');
    }

    final status = ThreatPublicationStatus.fromId(map['publicationStatus']?.toString());
    if (status == null || status == ThreatPublicationStatus.draft) {
      return (null, 'unpublished_or_draft');
    }

    final contentType = ThreatContentType.fromId(map['contentType']?.toString());
    if (contentType == null) return (null, 'invalid_content_type');

    final category = ThreatCategory.fromId(map['category']?.toString());
    if (category == null) return (null, 'invalid_category');

    final severity = ThreatSeverity.fromId(map['severity']?.toString());
    if (severity == null) return (null, 'invalid_severity');

    final titleAr = _clean(map['titleAr']);
    final titleEn = _clean(map['titleEn']);
    final summaryAr = _clean(map['summaryAr']);
    final summaryEn = _clean(map['summaryEn']);
    final explanationAr = _clean(map['explanationAr']);
    final explanationEn = _clean(map['explanationEn']);
    if (titleAr.isEmpty || titleEn.isEmpty || summaryAr.isEmpty || summaryEn.isEmpty) {
      return (null, 'missing_translation');
    }

    final sourceUrl = map['sourceUrl']?.toString().trim() ?? '';
    if (!ThreatSourceRegistry.isTrustedSourceUrl(sourceUrl)) {
      return (null, 'untrusted_or_unsafe_source_url');
    }

    final publishedAt = DateTime.tryParse(map['publishedAt']?.toString() ?? '')?.toUtc();
    final lastVerifiedAt = DateTime.tryParse(map['lastVerifiedAt']?.toString() ?? '')?.toUtc();
    final reviewExpiresAt = DateTime.tryParse(map['reviewExpiresAt']?.toString() ?? '')?.toUtc();
    if (publishedAt == null || lastVerifiedAt == null || reviewExpiresAt == null) {
      return (null, 'invalid_date');
    }
    if (publishedAt.isAfter(now.add(maxClockSkew))) {
      return (null, 'future_publication_date');
    }

    final imageAsset = _cleanNullable(map['imageAsset']);
    final safeImageAsset = (imageAsset != null &&
            imageAsset.startsWith('assets/images/cyberelle/') &&
            !imageAsset.contains('..'))
        ? imageAsset
        : null;

    final isExpired = status == ThreatPublicationStatus.expired || reviewExpiresAt.isBefore(now);

    return (
      ThreatAlert(
        id: id,
        contentType: contentType,
        titleAr: titleAr,
        titleEn: titleEn,
        summaryAr: summaryAr,
        summaryEn: summaryEn,
        explanationAr: explanationAr.isEmpty ? summaryAr : explanationAr,
        explanationEn: explanationEn.isEmpty ? summaryEn : explanationEn,
        whyItMattersAr: _clean(map['whyItMattersAr']),
        whyItMattersEn: _clean(map['whyItMattersEn']),
        whoAffectedAr: _clean(map['whoAffectedAr']),
        whoAffectedEn: _clean(map['whoAffectedEn']),
        category: category,
        severity: severity,
        affectedPlatforms: _cleanStringList(map['affectedPlatforms']),
        affectedProducts: _cleanStringList(map['affectedProducts']),
        geographicRelevance: _clean(map['geographicRelevance']).isEmpty
            ? 'global'
            : _clean(map['geographicRelevance']),
        warningSignsAr: _cleanStringList(map['warningSignsAr']),
        warningSignsEn: _cleanStringList(map['warningSignsEn']),
        recommendedActionsAr: _cleanStringList(map['recommendedActionsAr']),
        recommendedActionsEn: _cleanStringList(map['recommendedActionsEn']),
        avoidActionsAr: _cleanStringList(map['avoidActionsAr']),
        avoidActionsEn: _cleanStringList(map['avoidActionsEn']),
        sourceOrg: _clean(map['sourceOrg']),
        sourceUrl: sourceUrl,
        publishedAt: publishedAt,
        lastVerifiedAt: lastVerifiedAt,
        reviewExpiresAt: reviewExpiresAt,
        relatedLessonSlugs: _cleanStringList(map['relatedLessonSlugs']),
        relatedChecklistIds: _cleanStringList(map['relatedChecklistIds']),
        relatedCyberSosId: _cleanNullable(map['relatedCyberSosId']),
        imageAsset: safeImageAsset,
        publicationStatus: status,
        cveId: _cleanNullable(map['cveId']),
        cvssNote: _cleanNullable(map['cvssNote']),
        technicalDetailsAr: _cleanNullable(map['technicalDetailsAr']),
        technicalDetailsEn: _cleanNullable(map['technicalDetailsEn']),
        isExpired: isExpired,
      ),
      null,
    );
  }

  static String _clean(dynamic raw) {
    if (raw == null) return '';
    return BasirahPrivacyGuard.sanitizePlainText(raw.toString());
  }

  static String? _cleanNullable(dynamic raw) {
    final s = _clean(raw);
    return s.isEmpty ? null : s;
  }

  static List<String> _cleanStringList(dynamic raw) {
    if (raw is! List) return const [];
    final out = <String>[];
    for (final item in raw) {
      final s = _clean(item);
      if (s.isNotEmpty) out.add(s);
    }
    return out;
  }
}
