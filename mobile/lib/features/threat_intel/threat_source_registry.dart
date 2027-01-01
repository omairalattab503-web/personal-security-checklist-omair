import 'threat_intel_models.dart';

/// Curated allowlist of verified official cybersecurity authorities and
/// first-party platform security/help centers for Phase 5.
///
/// NOTE: Only official domains are accepted in validated remote manifests.
class ThreatSourceRegistry {
  const ThreatSourceRegistry._();

  /// Trusted hosts for published remote content manifests (HTTPS only).
  static const Set<String> allowedManifestHosts = {
    'raw.githubusercontent.com',
    'github.com',
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
  };

  /// Strict host allowlist for alert source URLs & platform references.
  static const Set<String> allowedSourceHosts = {
    'cisa.gov',
    'www.cisa.gov',
    'consumer.ftc.gov',
    'www.ftc.gov',
    'ncsc.gov.uk',
    'www.ncsc.gov.uk',
    'kb.cert.org',
    'www.cert.org',
    'source.android.com',
    'support.apple.com',
    'support.google.com',
    'safety.google',
    'msrc.microsoft.com',
    'support.microsoft.com',
    'help.instagram.com',
    'faq.whatsapp.com',
    'www.facebook.com',
    'facebook.com',
    'telegram.org',
    'support.tiktok.com',
    'help.snapchat.com',
    'help.x.com',
    'support.discord.com',
    'about.meta.com',
    'transparency.meta.com',
    'stopncii.org',
    'takeitdown.ncmec.org',
  };

  static const List<ThreatSource> sources = [
    ThreatSource(
      id: 'cisa_advisories',
      name: 'CISA Advisories',
      host: 'www.cisa.gov',
      officialUrl: 'https://www.cisa.gov/news-events/cybersecurity-advisories',
      feedFormat: 'html_manual',
      category: 'government',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'تنبيهات الأمن السيبراني الرسمية مع ملخصات توعوية موجزة وإسناد المصدر.',
      usageNoteEn: 'Official cybersecurity advisories summarized concisely with attribution.',
    ),
    ThreatSource(
      id: 'cisa_kev',
      name: 'CISA KEV Catalog',
      host: 'www.cisa.gov',
      officialUrl: 'https://www.cisa.gov/known-exploited-vulnerabilities-catalog',
      feedUrl: 'https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json',
      feedFormat: 'json',
      category: 'government',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'يُصفّى للثغرات المؤثرة على المستهلكين والأجهزة الشخصية فقط؛ يُحفظ كمسودة للمراجعة.',
      usageNoteEn: 'Filtered for consumer-relevant vulnerabilities only; staged as drafts for review.',
      isAutomatedDraftSource: true,
    ),
    ThreatSource(
      id: 'ftc_consumer',
      name: 'FTC Consumer Advice',
      host: 'consumer.ftc.gov',
      officialUrl: 'https://consumer.ftc.gov/',
      feedUrl: 'https://consumer.ftc.gov/blog/gd-rss.xml',
      feedFormat: 'rss',
      category: 'government',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'مرجع موثوق لأساليب الاحتيال الاستهلاكي والوظائف الوهمية والاحتيال العاطفي.',
      usageNoteEn: 'Trusted consumer fraud, job scam, romance scam, and phishing guidance.',
      isAutomatedDraftSource: true,
    ),
    ThreatSource(
      id: 'ncsc_uk',
      name: 'NCSC UK',
      host: 'www.ncsc.gov.uk',
      officialUrl: 'https://www.ncsc.gov.uk/',
      feedUrl: 'https://www.ncsc.gov.uk/api/1/services/v1/news-rss-feed.xml',
      feedFormat: 'rss',
      category: 'government',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'إرشادات رسمية للوقاية من التصيّد وحماية الحسابات والتعافي منها.',
      usageNoteEn: 'Official phishing prevention, account protection, and recovery guidance.',
      isAutomatedDraftSource: true,
    ),
    ThreatSource(
      id: 'cert_cc',
      name: 'CERT/CC',
      host: 'kb.cert.org',
      officialUrl: 'https://kb.cert.org/vuls/',
      feedFormat: 'html_manual',
      category: 'cert',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'ملاحظات الثغرات المنسّقة للمراجعة التحريرية عند تأثر المستخدمين.',
      usageNoteEn: 'Coordinated vulnerability notes reviewed editorially when relevant to consumers.',
    ),
    ThreatSource(
      id: 'android_bulletin',
      name: 'Android Security Bulletins',
      host: 'source.android.com',
      officialUrl: 'https://source.android.com/docs/security/bulletin',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'نشرات التحديثات الأمنية الرسمية لنظام Android.',
      usageNoteEn: 'Official Android OS security patch bulletins.',
    ),
    ThreatSource(
      id: 'apple_releases',
      name: 'Apple Security Releases',
      host: 'support.apple.com',
      officialUrl: 'https://support.apple.com/en-us/100100',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'ملاحظات التحديثات الأمنية الرسمية لأجهزة iPhone وiPad وMac.',
      usageNoteEn: 'Official security release notes for iPhone, iPad, and Mac.',
    ),
    ThreatSource(
      id: 'meta_instagram',
      name: 'Instagram Help Center',
      host: 'help.instagram.com',
      officialUrl: 'https://help.instagram.com/',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'المصدر الرسمي الأول لإعدادات الخصوصية والمصادقة الثنائية والبلاغات في Instagram.',
      usageNoteEn: 'Official first-party source for Instagram privacy, 2FA, and reporting.',
    ),
    ThreatSource(
      id: 'whatsapp_faq',
      name: 'WhatsApp Help Center',
      host: 'faq.whatsapp.com',
      officialUrl: 'https://faq.whatsapp.com/',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'التوثيق الرسمي للتحقق بخطوتين والأجهزة المرتبطة والإبلاغ عن الرسائل المشبوهة.',
      usageNoteEn: 'Official documentation for two-step verification, linked devices, and reporting.',
    ),
    ThreatSource(
      id: 'telegram_faq',
      name: 'Telegram Privacy & Security',
      host: 'telegram.org',
      officialUrl: 'https://telegram.org/faq',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'توضيح رسمي للفرق بين المحادثات السحابية والمحادثات السرية وإدارة الجلسات.',
      usageNoteEn: 'Official FAQ covering cloud chats vs Secret Chats and active sessions.',
    ),
    ThreatSource(
      id: 'google_safety',
      name: 'Google Account Help',
      host: 'support.google.com',
      officialUrl: 'https://support.google.com/accounts/',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'إرشادات رسمية لتأمين حسابات Google وYouTube واستعادتها.',
      usageNoteEn: 'Official security and recovery guidance for Google and YouTube accounts.',
    ),
    ThreatSource(
      id: 'microsoft_security',
      name: 'Microsoft Security',
      host: 'support.microsoft.com',
      officialUrl: 'https://support.microsoft.com/en-us/account-billing/',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'إرشادات رسمية لحماية حسابات Microsoft وأنظمة Windows.',
      usageNoteEn: 'Official protection guidance for Microsoft accounts and Windows.',
    ),
    ThreatSource(
      id: 'tiktok_support',
      name: 'TikTok Support',
      host: 'support.tiktok.com',
      officialUrl: 'https://support.tiktok.com/en/safety-hc',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'مركز الأمان الرسمي لتطبيق TikTok.',
      usageNoteEn: 'Official TikTok Safety Center documentation.',
    ),
    ThreatSource(
      id: 'snapchat_support',
      name: 'Snapchat Support',
      host: 'help.snapchat.com',
      officialUrl: 'https://help.snapchat.com/',
      feedFormat: 'html_manual',
      category: 'platform',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'إرشادات رسمية للخصوصية ومشاركة الموقع والإبلاغ في Snapchat.',
      usageNoteEn: 'Official Snapchat privacy, location sharing, and reporting guidance.',
    ),
    ThreatSource(
      id: 'stopncii',
      name: 'StopNCII.org',
      host: 'stopncii.org',
      officialUrl: 'https://stopncii.org/how-it-works/',
      feedFormat: 'html_manual',
      category: 'womens_safety',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'أداة دولية للبالغات (18+) لإنشاء بصمة رقمية محلية دون رفع الصور الأصلية.',
      usageNoteEn: 'International tool for adults (18+) generating local hashes without uploading images.',
    ),
    ThreatSource(
      id: 'takeitdown',
      name: 'Take It Down (NCMEC)',
      host: 'takeitdown.ncmec.org',
      officialUrl: 'https://takeitdown.ncmec.org/',
      feedFormat: 'html_manual',
      category: 'womens_safety',
      verifiedAt: '2026-12-31',
      usageNoteAr: 'خدمة دولية للمحتوى الخاص المصوّر لمن هم دون 18 عاماً عند الإنشاء عبر التجزئة المحلية.',
      usageNoteEn: 'International service for intimate imagery created while depicted person was under 18.',
    ),
  ];

  static bool isTrustedSourceUrl(String rawUrl) =>
      _isAllowedHttpsUrl(rawUrl, allowedSourceHosts);

  static bool isTrustedManifestUri(Uri uri) =>
      _isAllowedHttpsUri(uri, allowedManifestHosts);

  static bool _isAllowedHttpsUrl(String rawUrl, Set<String> allowlist) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || trimmed.length > 2048) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return _isAllowedHttpsUri(uri, allowlist);
  }

  static bool _isAllowedHttpsUri(Uri uri, Set<String> allowlist) {
    if (uri.scheme.toLowerCase() != 'https') return false;
    if (!uri.hasAuthority || uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    if (host.isEmpty) return false;
    if (allowlist.contains(host)) return true;
    for (final allowed in allowlist) {
      if (host.endsWith('.$allowed')) return true;
    }
    return false;
  }
}
