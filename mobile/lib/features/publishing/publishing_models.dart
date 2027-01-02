import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/link_launcher.dart';
import 'cloudinary_media_service.dart';

/// Matches backend `PostContentType` in `functions/src/types/models.ts`.
enum PublishedContentType {
  article('article'),
  story('story'),
  securityAlert('security_alert');

  const PublishedContentType(this.wireValue);
  final String wireValue;

  static PublishedContentType fromWire(String? raw) {
    return switch (raw?.trim()) {
      'story' => PublishedContentType.story,
      'security_alert' => PublishedContentType.securityAlert,
      _ => PublishedContentType.article,
    };
  }
}

/// Matches backend `AlertSeverity` in `functions/src/types/models.ts`.
enum PublishedAlertSeverity {
  info('info'),
  warning('warning'),
  critical('critical');

  const PublishedAlertSeverity(this.wireValue);
  final String wireValue;

  static PublishedAlertSeverity? tryFromWire(String? raw) {
    return switch (raw?.trim()) {
      'info' => PublishedAlertSeverity.info,
      'warning' => PublishedAlertSeverity.warning,
      'critical' => PublishedAlertSeverity.critical,
      _ => null,
    };
  }
}

enum PostBlockType {
  heading,
  paragraph,
  bulletList,
  orderedList,
  quote,
  calloutWarning,
  linkCard,
  image,
  video,
}

final RegExp _htmlTagRe = RegExp(r'<[^>]*>');
final RegExp _scriptBlockRe = RegExp(
  r'<(script|style|iframe|object|embed)[^>]*>[\s\S]*?</\1>',
  caseSensitive: false,
);
final RegExp _controlCharsRe = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

/// Removes raw HTML/script payloads and control characters from remote text.
String sanitizeRemoteText(Object? raw, {int maxLength = 8000}) {
  if (raw == null) return '';
  var s = raw.toString();
  s = s.replaceAll(_scriptBlockRe, '');
  s = s.replaceAll(_htmlTagRe, '');
  s = s.replaceAll(_controlCharsRe, '');
  s = s.trim();
  if (s.length > maxLength) {
    s = s.substring(0, maxLength);
  }
  return s;
}

DateTime? parseFirestoreDate(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate().toUtc();
  if (value is DateTime) return value.toUtc();
  if (value is String) return DateTime.tryParse(value)?.toUtc();
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
  return null;
}

List<String> _parseStringList(
  Object? raw, {
  int maxItems = 100,
  int maxItemLength = 1000,
}) {
  if (raw is! List) return const [];
  final out = <String>[];
  for (final item in raw) {
    final clean = sanitizeRemoteText(item, maxLength: maxItemLength);
    if (clean.isNotEmpty) {
      out.add(clean);
      if (out.length >= maxItems) break;
    }
  }
  return List.unmodifiable(out);
}

/// Strictly typed structured content block mirroring M5 `ContentBlock`.
/// Never accepts raw HTML or executable script markup.
class PostContentBlock {
  const PostContentBlock({
    required this.type,
    this.level = 2,
    this.text = '',
    this.items = const [],
    this.attribution,
    this.title,
    this.description,
    this.url,
    this.mediaId,
    this.alt,
    this.caption,
    this.streamUrl,
    this.posterUrl,
    this.durationSec,
  });

  final PostBlockType type;
  final int level;
  final String text;
  final List<String> items;
  final String? attribution;
  final String? title;
  final String? description;
  final String? url;
  final String? mediaId;
  final String? alt;
  final String? caption;
  final String? streamUrl;
  final String? posterUrl;
  final int? durationSec;

  static PostContentBlock? tryFromMap(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final rawType = map['type']?.toString().trim();
    switch (rawType) {
      case 'heading':
        final text = sanitizeRemoteText(map['text'], maxLength: 300);
        if (text.isEmpty) return null;
        final lvl = (map['level'] as num?)?.toInt() == 3 ? 3 : 2;
        return PostContentBlock(
          type: PostBlockType.heading,
          level: lvl,
          text: text,
        );
      case 'paragraph':
        final text = sanitizeRemoteText(map['text'], maxLength: 6000);
        if (text.isEmpty) return null;
        return PostContentBlock(type: PostBlockType.paragraph, text: text);
      case 'bullet_list':
        final items = _parseStringList(map['items'], maxItems: 60);
        if (items.isEmpty) return null;
        return PostContentBlock(type: PostBlockType.bulletList, items: items);
      case 'ordered_list':
        final items = _parseStringList(map['items'], maxItems: 60);
        if (items.isEmpty) return null;
        return PostContentBlock(type: PostBlockType.orderedList, items: items);
      case 'quote':
        final text = sanitizeRemoteText(map['text'], maxLength: 1500);
        if (text.isEmpty) return null;
        final attr = sanitizeRemoteText(map['attribution'], maxLength: 200);
        return PostContentBlock(
          type: PostBlockType.quote,
          text: text,
          attribution: attr.isEmpty ? null : attr,
        );
      case 'callout_warning':
        final title = sanitizeRemoteText(map['title'], maxLength: 200);
        final text = sanitizeRemoteText(map['text'], maxLength: 2000);
        if (title.isEmpty && text.isEmpty) return null;
        return PostContentBlock(
          type: PostBlockType.calloutWarning,
          title: title,
          text: text,
        );
      case 'link_card':
        final rawUrl = map['url']?.toString().trim() ?? '';
        if (!LinkLauncher.isSafeExternalUrl(rawUrl)) return null;
        final title = sanitizeRemoteText(map['title'], maxLength: 200);
        if (title.isEmpty) return null;
        final desc = sanitizeRemoteText(map['description'], maxLength: 500);
        return PostContentBlock(
          type: PostBlockType.linkCard,
          title: title,
          description: desc.isEmpty ? null : desc,
          url: rawUrl,
        );
      case 'image':
        final url = CloudinaryUrlPolicy.sanitizeOrNull(map['url']?.toString());
        final mediaId = sanitizeRemoteText(map['mediaId'], maxLength: 128);
        if (url == null && mediaId.isEmpty) return null;
        if (url != null && CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(url)) {
          return null;
        }
        final alt = sanitizeRemoteText(map['alt'], maxLength: 300);
        final caption = sanitizeRemoteText(map['caption'], maxLength: 400);
        return PostContentBlock(
          type: PostBlockType.image,
          mediaId: mediaId.isEmpty ? null : mediaId,
          url: url,
          alt: alt,
          caption: caption.isEmpty ? null : caption,
        );
      case 'video':
        final stream =
            CloudinaryUrlPolicy.sanitizeOrNull(map['streamUrl']?.toString());
        final poster =
            CloudinaryUrlPolicy.sanitizeOrNull(map['posterUrl']?.toString());
        final mediaId = sanitizeRemoteText(map['mediaId'], maxLength: 128);
        if (stream == null && mediaId.isEmpty) return null;
        if (stream != null &&
            CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(stream)) {
          return null;
        }
        final caption = sanitizeRemoteText(map['caption'], maxLength: 400);
        final dur = (map['durationSec'] as num?)?.toInt();
        return PostContentBlock(
          type: PostBlockType.video,
          mediaId: mediaId.isEmpty ? null : mediaId,
          streamUrl: stream,
          posterUrl: poster,
          durationSec: (dur != null && dur > 0) ? dur : null,
          caption: caption.isEmpty ? null : caption,
        );
      default:
        return null;
    }
  }

  Map<String, dynamic> toJson() {
    return switch (type) {
      PostBlockType.heading => {
          'type': 'heading',
          'level': level,
          'text': text,
        },
      PostBlockType.paragraph => {'type': 'paragraph', 'text': text},
      PostBlockType.bulletList => {'type': 'bullet_list', 'items': items},
      PostBlockType.orderedList => {'type': 'ordered_list', 'items': items},
      PostBlockType.quote => {
          'type': 'quote',
          'text': text,
          if (attribution != null) 'attribution': attribution,
        },
      PostBlockType.calloutWarning => {
          'type': 'callout_warning',
          'title': title ?? '',
          'text': text,
        },
      PostBlockType.linkCard => {
          'type': 'link_card',
          'title': title ?? '',
          if (description != null) 'description': description,
          'url': url ?? '',
        },
      PostBlockType.image => {
          'type': 'image',
          if (mediaId != null) 'mediaId': mediaId,
          if (url != null) 'url': url,
          'alt': alt ?? '',
          if (caption != null) 'caption': caption,
        },
      PostBlockType.video => {
          'type': 'video',
          if (mediaId != null) 'mediaId': mediaId,
          if (streamUrl != null) 'streamUrl': streamUrl,
          if (posterUrl != null) 'posterUrl': posterUrl,
          if (durationSec != null) 'durationSec': durationSec,
          if (caption != null) 'caption': caption,
        },
    };
  }
}

class PostCoverUrls {
  const PostCoverUrls({
    required this.thumb400,
    required this.card800,
    required this.hero1200,
    this.altAr = '',
    this.altEn = '',
  });

  final String thumb400;
  final String card800;
  final String hero1200;
  final String altAr;
  final String altEn;

  bool get hasAnyValidUrl =>
      CloudinaryUrlPolicy.isValidDeliveryUrl(thumb400) ||
      CloudinaryUrlPolicy.isValidDeliveryUrl(card800) ||
      CloudinaryUrlPolicy.isValidDeliveryUrl(hero1200);

  String alt(bool isAr) => isAr ? (altAr.isNotEmpty ? altAr : altEn) : (altEn.isNotEmpty ? altEn : altAr);

  static PostCoverUrls? tryFromMap(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final t = CloudinaryUrlPolicy.sanitizeOrNull(map['thumb400']?.toString());
    final c = CloudinaryUrlPolicy.sanitizeOrNull(map['card800']?.toString());
    final h = CloudinaryUrlPolicy.sanitizeOrNull(map['hero1200']?.toString());
    if (t == null && c == null && h == null) return null;
    // Never admit authenticated private URLs into public post cover models.
    if (CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(t) ||
        CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(c) ||
        CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(h)) {
      return null;
    }
    final fallback = c ?? h ?? t!;
    return PostCoverUrls(
      thumb400: t ?? fallback,
      card800: c ?? fallback,
      hero1200: h ?? fallback,
      altAr: sanitizeRemoteText(map['altAr'], maxLength: 300),
      altEn: sanitizeRemoteText(map['altEn'], maxLength: 300),
    );
  }

  Map<String, dynamic> toJson() => {
        'thumb400': thumb400,
        'card800': card800,
        'hero1200': hero1200,
        'altAr': altAr,
        'altEn': altEn,
      };
}

class PostGalleryItem {
  const PostGalleryItem({
    required this.mediaId,
    required this.thumb400,
    required this.full1200,
    this.altAr = '',
    this.altEn = '',
  });

  final String mediaId;
  final String thumb400;
  final String full1200;
  final String altAr;
  final String altEn;

  String alt(bool isAr) => isAr ? (altAr.isNotEmpty ? altAr : altEn) : (altEn.isNotEmpty ? altEn : altAr);

  static PostGalleryItem? tryFromMap(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final t = CloudinaryUrlPolicy.sanitizeOrNull(map['thumb400']?.toString());
    final f = CloudinaryUrlPolicy.sanitizeOrNull(map['full1200']?.toString());
    if (t == null && f == null) return null;
    if (CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(t) ||
        CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(f)) {
      return null;
    }
    final fallback = f ?? t!;
    return PostGalleryItem(
      mediaId: sanitizeRemoteText(map['mediaId'], maxLength: 128),
      thumb400: t ?? fallback,
      full1200: f ?? fallback,
      altAr: sanitizeRemoteText(map['altAr'], maxLength: 300),
      altEn: sanitizeRemoteText(map['altEn'], maxLength: 300),
    );
  }

  Map<String, dynamic> toJson() => {
        'mediaId': mediaId,
        'thumb400': thumb400,
        'full1200': full1200,
        'altAr': altAr,
        'altEn': altEn,
      };
}

class PostVideoDelivery {
  const PostVideoDelivery({
    required this.posterUrl,
    required this.streamUrl,
    this.durationSec = 0,
    this.width = 0,
    this.height = 0,
  });

  final String posterUrl;
  final String streamUrl;
  final int durationSec;
  final int width;
  final int height;

  static PostVideoDelivery? tryFromMap(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final stream =
        CloudinaryUrlPolicy.sanitizeOrNull(map['streamUrl']?.toString());
    if (stream == null ||
        CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(stream)) {
      return null;
    }
    final poster =
        CloudinaryUrlPolicy.sanitizeOrNull(map['posterUrl']?.toString()) ?? '';
    return PostVideoDelivery(
      posterUrl: CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(poster)
          ? ''
          : poster,
      streamUrl: stream,
      durationSec: ((map['durationSec'] as num?)?.toInt() ?? 0).clamp(0, 7200),
      width: ((map['width'] as num?)?.toInt() ?? 0).clamp(0, 7680),
      height: ((map['height'] as num?)?.toInt() ?? 0).clamp(0, 4320),
    );
  }

  Map<String, dynamic> toJson() => {
        'posterUrl': posterUrl,
        'streamUrl': streamUrl,
        'durationSec': durationSec,
        'width': width,
        'height': height,
      };
}

/// Publicly published CYBERELLE post read from `/posts/{postId}`.
///
/// Internal editorial/admin fields (`lastReviewNote`, `authorUid`,
/// `updatedByUid`, `scheduledAt`, `notificationSentAt`, `currentVersion`)
/// are intentionally **absent** and never parsed or cached.
class PublishedPost {
  const PublishedPost({
    required this.id,
    required this.slug,
    required this.contentType,
    this.alertSeverity,
    required this.titleAr,
    required this.titleEn,
    required this.summaryAr,
    required this.summaryEn,
    this.blocksAr = const [],
    this.blocksEn = const [],
    this.markdownAr = '',
    this.markdownEn = '',
    this.coverMediaId,
    this.coverUrls,
    this.galleryItems = const [],
    this.videoMediaId,
    this.videoDelivery,
    required this.categoryId,
    this.tagIds = const [],
    this.authorDisplayName = 'CYBERELLE Team',
    this.featured = false,
    this.readingTimeMin = 2,
    required this.publishedAt,
    this.updatedAt,
  });

  /// Tolerance window for slight mobile device clock skew.
  static const Duration futurePublishTolerance = Duration(minutes: 2);

  final String id;
  final String slug;
  final PublishedContentType contentType;
  final PublishedAlertSeverity? alertSeverity;
  final String titleAr;
  final String titleEn;
  final String summaryAr;
  final String summaryEn;
  final List<PostContentBlock> blocksAr;
  final List<PostContentBlock> blocksEn;
  final String markdownAr;
  final String markdownEn;
  final String? coverMediaId;
  final PostCoverUrls? coverUrls;
  final List<PostGalleryItem> galleryItems;
  final String? videoMediaId;
  final PostVideoDelivery? videoDelivery;
  final String categoryId;
  final List<String> tagIds;
  final String authorDisplayName;
  final bool featured;
  final int readingTimeMin;
  final DateTime publishedAt;
  final DateTime? updatedAt;

  String title(bool isAr) =>
      isAr ? (titleAr.isNotEmpty ? titleAr : titleEn) : (titleEn.isNotEmpty ? titleEn : titleAr);

  String summary(bool isAr) =>
      isAr ? (summaryAr.isNotEmpty ? summaryAr : summaryEn) : (summaryEn.isNotEmpty ? summaryEn : summaryAr);

  List<PostContentBlock> blocks(bool isAr) {
    final primary = isAr ? blocksAr : blocksEn;
    if (primary.isNotEmpty) return primary;
    return isAr ? blocksEn : blocksAr;
  }

  String markdown(bool isAr) {
    final primary = isAr ? markdownAr : markdownEn;
    if (primary.isNotEmpty) return primary;
    return isAr ? markdownEn : markdownAr;
  }

  String coverAlt(bool isAr) => coverUrls?.alt(isAr) ?? title(isAr);

  String get formattedPublishedDate {
    final d = publishedAt.toLocal();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Defense-in-depth parser. Returns `null` for drafts, pending reviews,
  /// scheduled future posts, archived/internal docs, or malformed payloads.
  static PublishedPost? tryFromMap(
    String id,
    Map<String, dynamic> map, {
    DateTime? now,
  }) {
    final cleanId = sanitizeRemoteText(id, maxLength: 128);
    if (cleanId.isEmpty) return null;

    if (map['status']?.toString() != 'published') return null;
    if (map['visibility']?.toString() != 'public') return null;

    final publishedAt = parseFirestoreDate(map['publishedAt']);
    if (publishedAt == null) return null;

    final referenceNow = (now ?? DateTime.now().toUtc()).toUtc();
    if (publishedAt.isAfter(referenceNow.add(futurePublishTolerance))) {
      return null;
    }

    final titleAr = sanitizeRemoteText(map['titleAr'], maxLength: 240);
    final titleEn = sanitizeRemoteText(map['titleEn'], maxLength: 240);
    if (titleAr.isEmpty && titleEn.isEmpty) return null;

    final slug = sanitizeRemoteText(map['slug'], maxLength: 160);
    final blocksAr = _parseBlocks(map['blocksAr']);
    final blocksEn = _parseBlocks(map['blocksEn']);

    final rawGallery = map['galleryItems'];
    final gallery = <PostGalleryItem>[];
    if (rawGallery is List) {
      for (final g in rawGallery) {
        final parsed = PostGalleryItem.tryFromMap(g);
        if (parsed != null) {
          gallery.add(parsed);
          if (gallery.length >= 20) break;
        }
      }
    }

    final rawCoverId = sanitizeRemoteText(map['coverMediaId'], maxLength: 128);
    final rawVideoId = sanitizeRemoteText(map['videoMediaId'], maxLength: 128);
    final rawAuthor =
        sanitizeRemoteText(map['authorDisplayName'], maxLength: 80);

    return PublishedPost(
      id: cleanId,
      slug: slug.isEmpty ? cleanId : slug,
      contentType: PublishedContentType.fromWire(map['contentType']?.toString()),
      alertSeverity:
          PublishedAlertSeverity.tryFromWire(map['alertSeverity']?.toString()),
      titleAr: titleAr,
      titleEn: titleEn,
      summaryAr: sanitizeRemoteText(map['summaryAr'], maxLength: 600),
      summaryEn: sanitizeRemoteText(map['summaryEn'], maxLength: 600),
      blocksAr: blocksAr,
      blocksEn: blocksEn,
      markdownAr: sanitizeRemoteText(map['markdownAr'], maxLength: 40000),
      markdownEn: sanitizeRemoteText(map['markdownEn'], maxLength: 40000),
      coverMediaId: rawCoverId.isEmpty ? null : rawCoverId,
      coverUrls: PostCoverUrls.tryFromMap(map['coverUrls']),
      galleryItems: List.unmodifiable(gallery),
      videoMediaId: rawVideoId.isEmpty ? null : rawVideoId,
      videoDelivery: PostVideoDelivery.tryFromMap(map['videoDelivery']),
      categoryId: sanitizeRemoteText(map['categoryId'], maxLength: 100),
      tagIds: _parseStringList(map['tagIds'], maxItems: 20, maxItemLength: 80),
      authorDisplayName: rawAuthor.isEmpty ? 'CYBERELLE Team' : rawAuthor,
      featured: map['featured'] == true,
      readingTimeMin: ((map['readingTimeMin'] as num?)?.toInt() ?? 2).clamp(1, 90),
      publishedAt: publishedAt,
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }

  static List<PostContentBlock> _parseBlocks(Object? raw) {
    if (raw is! List) return const [];
    final out = <PostContentBlock>[];
    for (final entry in raw) {
      final block = PostContentBlock.tryFromMap(entry);
      if (block != null) {
        out.add(block);
        if (out.length >= 120) break;
      }
    }
    return List.unmodifiable(out);
  }

  /// Safe cache representation containing strictly public, non-editorial fields.
  Map<String, dynamic> toCacheJson() => {
        'id': id,
        'status': 'published',
        'visibility': 'public',
        'slug': slug,
        'contentType': contentType.wireValue,
        if (alertSeverity != null) 'alertSeverity': alertSeverity!.wireValue,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'summaryAr': summaryAr,
        'summaryEn': summaryEn,
        'blocksAr': blocksAr.map((b) => b.toJson()).toList(),
        'blocksEn': blocksEn.map((b) => b.toJson()).toList(),
        'markdownAr': markdownAr,
        'markdownEn': markdownEn,
        if (coverMediaId != null) 'coverMediaId': coverMediaId,
        if (coverUrls != null) 'coverUrls': coverUrls!.toJson(),
        'galleryItems': galleryItems.map((g) => g.toJson()).toList(),
        if (videoMediaId != null) 'videoMediaId': videoMediaId,
        if (videoDelivery != null) 'videoDelivery': videoDelivery!.toJson(),
        'categoryId': categoryId,
        'tagIds': tagIds,
        'authorDisplayName': authorDisplayName,
        'featured': featured,
        'readingTimeMin': readingTimeMin,
        'publishedAt': publishedAt.toUtc().toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
      };

  static PublishedPost? fromCacheJson(Map<String, dynamic> json, {DateTime? now}) {
    final id = json['id']?.toString() ?? '';
    return tryFromMap(id, json, now: now);
  }
}

/// Active category mirrored from `/categories/{categoryId}`.
class PublishingCategory {
  const PublishingCategory({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.iconKey = 'shield',
    this.accentColorKey = 'gold',
    this.sortOrder = 0,
    this.postCount = 0,
  });

  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final String iconKey;
  final String accentColorKey;
  final int sortOrder;
  final int postCount;

  String name(bool isAr) => isAr ? (nameAr.isNotEmpty ? nameAr : nameEn) : (nameEn.isNotEmpty ? nameEn : nameAr);
  String description(bool isAr) => isAr ? descriptionAr : descriptionEn;

  static PublishingCategory? tryFromMap(String id, Map<String, dynamic> map) {
    if (map['active'] != true) return null;
    final cleanId = sanitizeRemoteText(id, maxLength: 100);
    if (cleanId.isEmpty) return null;
    final nameAr = sanitizeRemoteText(map['nameAr'], maxLength: 120);
    final nameEn = sanitizeRemoteText(map['nameEn'], maxLength: 120);
    if (nameAr.isEmpty && nameEn.isEmpty) return null;
    return PublishingCategory(
      id: cleanId,
      slug: sanitizeRemoteText(map['slug'], maxLength: 120).isEmpty
          ? cleanId
          : sanitizeRemoteText(map['slug'], maxLength: 120),
      nameAr: nameAr,
      nameEn: nameEn,
      descriptionAr: sanitizeRemoteText(map['descriptionAr'], maxLength: 400),
      descriptionEn: sanitizeRemoteText(map['descriptionEn'], maxLength: 400),
      iconKey: sanitizeRemoteText(map['iconKey'], maxLength: 40),
      accentColorKey: sanitizeRemoteText(map['accentColorKey'], maxLength: 40),
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      postCount: ((map['postCount'] as num?)?.toInt() ?? 0).clamp(0, 100000),
    );
  }

  Map<String, dynamic> toCacheJson() => {
        'id': id,
        'active': true,
        'slug': slug,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'descriptionAr': descriptionAr,
        'descriptionEn': descriptionEn,
        'iconKey': iconKey,
        'accentColorKey': accentColorKey,
        'sortOrder': sortOrder,
        'postCount': postCount,
      };

  /// Mirrors the 10 approved default categories from `functions/src/types/models.ts`.
  static const List<PublishingCategory> defaultFallbackCategories = [
    PublishingCategory(
      id: 'digital-safety',
      slug: 'digital-safety',
      nameAr: 'الأمان الرقمي',
      nameEn: 'Digital Safety',
      iconKey: 'shield',
      accentColorKey: 'gold',
      sortOrder: 1,
    ),
    PublishingCategory(
      id: 'cybersecurity-awareness',
      slug: 'cybersecurity-awareness',
      nameAr: 'التوعية بالأمن السيبراني',
      nameEn: 'Cybersecurity Awareness',
      iconKey: 'lightbulb',
      accentColorKey: 'info',
      sortOrder: 2,
    ),
    PublishingCategory(
      id: 'privacy-protection',
      slug: 'privacy-protection',
      nameAr: 'حماية الخصوصية',
      nameEn: 'Privacy Protection',
      iconKey: 'lock',
      accentColorKey: 'essential',
      sortOrder: 3,
    ),
    PublishingCategory(
      id: 'social-media-safety',
      slug: 'social-media-safety',
      nameAr: 'أمان منصات التواصل',
      nameEn: 'Social Media Safety',
      iconKey: 'share',
      accentColorKey: 'accentSecondary',
      sortOrder: 4,
    ),
    PublishingCategory(
      id: 'online-fraud',
      slug: 'online-fraud',
      nameAr: 'الاحتيال الإلكتروني',
      nameEn: 'Online Fraud',
      iconKey: 'warning',
      accentColorKey: 'optional',
      sortOrder: 5,
    ),
    PublishingCategory(
      id: 'phishing-awareness',
      slug: 'phishing-awareness',
      nameAr: 'التوعية بالتصيد الاحتيالي',
      nameEn: 'Phishing Awareness',
      iconKey: 'phishing',
      accentColorKey: 'advanced',
      sortOrder: 6,
    ),
    PublishingCategory(
      id: 'account-protection',
      slug: 'account-protection',
      nameAr: 'حماية الحسابات',
      nameEn: 'Account Protection',
      iconKey: 'verified_user',
      accentColorKey: 'essential',
      sortOrder: 7,
    ),
    PublishingCategory(
      id: 'ai-safety',
      slug: 'ai-safety',
      nameAr: 'أمان الذكاء الاصطناعي',
      nameEn: 'Artificial Intelligence Safety',
      iconKey: 'auto_awesome',
      accentColorKey: 'accentSecondary',
      sortOrder: 8,
    ),
    PublishingCategory(
      id: 'real-stories',
      slug: 'real-stories',
      nameAr: 'قصص سيبرانية واقعية',
      nameEn: 'Real Cybersecurity Stories',
      iconKey: 'auto_stories',
      accentColorKey: 'gold',
      sortOrder: 9,
    ),
    PublishingCategory(
      id: 'security-alerts',
      slug: 'security-alerts',
      nameAr: 'تنبيهات أمنية مهمة',
      nameEn: 'Important Security Alerts',
      iconKey: 'notifications_active',
      accentColorKey: 'advanced',
      sortOrder: 10,
    ),
  ];
}

/// Active tag mirrored from `/tags/{tagId}`.
class PublishingTag {
  const PublishingTag({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.postCount = 0,
  });

  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final int postCount;

  String name(bool isAr) => isAr ? (nameAr.isNotEmpty ? nameAr : nameEn) : (nameEn.isNotEmpty ? nameEn : nameAr);

  static PublishingTag? tryFromMap(String id, Map<String, dynamic> map) {
    if (map['active'] != true) return null;
    final cleanId = sanitizeRemoteText(id, maxLength: 80);
    if (cleanId.isEmpty) return null;
    final nameAr = sanitizeRemoteText(map['nameAr'], maxLength: 80);
    final nameEn = sanitizeRemoteText(map['nameEn'], maxLength: 80);
    if (nameAr.isEmpty && nameEn.isEmpty) return null;
    return PublishingTag(
      id: cleanId,
      slug: sanitizeRemoteText(map['slug'], maxLength: 80).isEmpty
          ? cleanId
          : sanitizeRemoteText(map['slug'], maxLength: 80),
      nameAr: nameAr,
      nameEn: nameEn,
      postCount: ((map['postCount'] as num?)?.toInt() ?? 0).clamp(0, 100000),
    );
  }

  Map<String, dynamic> toCacheJson() => {
        'id': id,
        'active': true,
        'slug': slug,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'postCount': postCount,
      };
}

/// Read-only public configuration from `/platform_settings/public`.
class PublicPlatformSettings {
  const PublicPlatformSettings({
    this.publishingEnabled = true,
    this.featuredPostLimit = 5,
    this.maintenanceBannerAr,
    this.maintenanceBannerEn,
  });

  final bool publishingEnabled;
  final int featuredPostLimit;
  final String? maintenanceBannerAr;
  final String? maintenanceBannerEn;

  String? banner(bool isAr) {
    final text = isAr ? maintenanceBannerAr : maintenanceBannerEn;
    return (text != null && text.trim().isNotEmpty) ? text.trim() : null;
  }

  static PublicPlatformSettings fromMap(Map<String, dynamic>? map) {
    if (map == null) return const PublicPlatformSettings();
    final ar = sanitizeRemoteText(map['maintenanceBannerAr'], maxLength: 300);
    final en = sanitizeRemoteText(map['maintenanceBannerEn'], maxLength: 300);
    return PublicPlatformSettings(
      publishingEnabled: map['publishingEnabled'] != false,
      featuredPostLimit:
          ((map['featuredPostLimit'] as num?)?.toInt() ?? 5).clamp(1, 20),
      maintenanceBannerAr: ar.isEmpty ? null : ar,
      maintenanceBannerEn: en.isEmpty ? null : en,
    );
  }
}

class PostsPageResult {
  const PostsPageResult({
    required this.posts,
    this.cursor,
    required this.hasMore,
  });

  final List<PublishedPost> posts;
  final Object? cursor;
  final bool hasMore;
}

enum PublishingFailure {
  offline,
  permissionDenied,
  sessionExpired,
  indexMissing,
  unknown,
}

class PublishingException implements Exception {
  const PublishingException(this.failure);

  final PublishingFailure failure;

  @override
  String toString() => 'PublishingException(${failure.name})';
}
