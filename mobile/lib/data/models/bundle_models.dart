class LocalizedSectionCopy {
  const LocalizedSectionCopy({
    required this.title,
    required this.description,
    required this.intro,
  });

  final String title;
  final String description;
  final String intro;

  factory LocalizedSectionCopy.fromJson(Map<String, dynamic> json) {
    return LocalizedSectionCopy(
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      intro: (json['intro'] ?? '').toString(),
    );
  }
}

class LocalizedItemCopy {
  const LocalizedItemCopy({
    required this.point,
    required this.details,
  });

  final String point;
  final String details;

  factory LocalizedItemCopy.fromJson(Map<String, dynamic> json) {
    return LocalizedItemCopy(
      point: (json['point'] ?? '').toString(),
      details: (json['details'] ?? '').toString(),
    );
  }
}

class SoftwareLink {
  const SoftwareLink({
    required this.titleEn,
    required this.titleAr,
    required this.url,
    required this.description,
  });

  final String titleEn;
  final String titleAr;
  final String url;
  final String description;

  String title(bool isAr) => isAr ? titleAr : titleEn;

  factory SoftwareLink.fromJson(Map<String, dynamic> json) {
    return SoftwareLink(
      titleEn: (json['titleEn'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.priority,
    required this.en,
    required this.ar,
  });

  final String id;
  final String priority;
  final LocalizedItemCopy en;
  final LocalizedItemCopy ar;

  LocalizedItemCopy copy(bool isAr) => isAr ? ar : en;

  int get priorityRank => switch (priority.toLowerCase()) {
        'essential' => 0,
        'optional' => 1,
        'advanced' => 2,
        _ => 3,
      };

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    return ChecklistItem(
      id: (json['id'] ?? '').toString(),
      priority: (json['priority'] ?? 'Essential').toString(),
      en: LocalizedItemCopy.fromJson(Map<String, dynamic>.from(json['en'] as Map)),
      ar: LocalizedItemCopy.fromJson(Map<String, dynamic>.from(json['ar'] as Map)),
    );
  }
}

class SecuritySection {
  const SecuritySection({
    required this.slug,
    required this.icon,
    required this.color,
    required this.en,
    required this.ar,
    required this.softwareLinks,
    required this.checklist,
  });

  final String slug;
  final String icon;
  final String color;
  final LocalizedSectionCopy en;
  final LocalizedSectionCopy ar;
  final List<SoftwareLink> softwareLinks;
  final List<ChecklistItem> checklist;

  LocalizedSectionCopy copy(bool isAr) => isAr ? ar : en;

  factory SecuritySection.fromJson(Map<String, dynamic> json) {
    final linksJson = (json['softwareLinks'] as List?) ?? const [];
    final itemsJson = (json['checklist'] as List?) ?? const [];
    return SecuritySection(
      slug: (json['slug'] ?? '').toString(),
      icon: (json['icon'] ?? 'shield').toString(),
      color: (json['color'] ?? 'gold').toString(),
      en: LocalizedSectionCopy.fromJson(Map<String, dynamic>.from(json['en'] as Map)),
      ar: LocalizedSectionCopy.fromJson(Map<String, dynamic>.from(json['ar'] as Map)),
      softwareLinks: linksJson
          .map((e) => SoftwareLink.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
      checklist: itemsJson
          .map((e) => ChecklistItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}

class LocalizedArticleCopy {
  const LocalizedArticleCopy({
    required this.title,
    required this.description,
    required this.body,
    required this.warning,
  });

  final String title;
  final String description;
  final String body;
  final String warning;

  factory LocalizedArticleCopy.fromJson(Map<String, dynamic> json) {
    return LocalizedArticleCopy(
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      warning: (json['warning'] ?? '').toString(),
    );
  }
}

class GuideArticle {
  const GuideArticle({
    required this.slug,
    required this.summary,
    required this.en,
    required this.ar,
  });

  final String slug;
  final bool summary;
  final LocalizedArticleCopy en;
  final LocalizedArticleCopy ar;

  LocalizedArticleCopy copy(bool isAr) => isAr ? ar : en;

  factory GuideArticle.fromJson(Map<String, dynamic> json) {
    return GuideArticle(
      slug: (json['slug'] ?? '').toString(),
      summary: json['summary'] == true,
      en: LocalizedArticleCopy.fromJson(Map<String, dynamic>.from(json['en'] as Map)),
      ar: LocalizedArticleCopy.fromJson(Map<String, dynamic>.from(json['ar'] as Map)),
    );
  }
}

class NexaryxBundle {
  const NexaryxBundle({
    required this.version,
    required this.sections,
    required this.articles,
  });

  final int version;
  final List<SecuritySection> sections;
  final List<GuideArticle> articles;

  int get totalItems => sections.fold<int>(0, (sum, s) => sum + s.checklist.length);

  SecuritySection? sectionBySlug(String slug) {
    for (final s in sections) {
      if (s.slug == slug) return s;
    }
    return null;
  }

  GuideArticle? articleBySlug(String slug) {
    for (final a in articles) {
      if (a.slug == slug) return a;
    }
    return null;
  }

  factory NexaryxBundle.fromJson(Map<String, dynamic> json) {
    final sectionsJson = (json['sections'] as List?) ?? const [];
    final articlesJson = (json['articles'] as List?) ?? const [];
    return NexaryxBundle(
      version: (json['version'] as num?)?.toInt() ?? 1,
      sections: sectionsJson
          .map((e) => SecuritySection.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
      articles: articlesJson
          .map((e) => GuideArticle.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}
