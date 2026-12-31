import 'package:flutter/material.dart';

import '../../core/utils/link_launcher.dart';

/// Configurable developer contact channels.
///
/// Only verified, real details should be populated here. Any `null` or empty
/// field renders as a visually muted, inactive placeholder button so no fake
/// phone numbers, email addresses, or URLs are ever exposed or launched.
class DeveloperContactConfig {
  const DeveloperContactConfig({
    this.whatsappUrl,
    this.email,
    this.linkedInUrl,
    this.githubUrl,
    this.portfolioUrl,
  });

  /// Default verified contact configuration shipped with the app.
  static const defaults = DeveloperContactConfig(
    githubUrl: 'https://github.com/omairalattab503-web',
  );

  final String? whatsappUrl;
  final String? email;
  final String? linkedInUrl;
  final String? githubUrl;
  final String? portfolioUrl;

  /// Resolves a configured contact target into a validated external URL string,
  /// or returns `null` if unconfigured or unsafe.
  static String? resolvedTarget(String? raw, {bool isEmail = false}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final candidate = isEmail
        ? (trimmed.toLowerCase().startsWith('mailto:') ? trimmed : 'mailto:$trimmed')
        : trimmed;
    if (isEmail) {
      final addr = candidate.substring('mailto:'.length);
      if (!addr.contains('@') || addr.startsWith('@') || addr.endsWith('@')) {
        return null;
      }
    }
    return LinkLauncher.isSafeExternalUrl(candidate) ? candidate : null;
  }

  String? get resolvedWhatsapp => resolvedTarget(whatsappUrl);
  String? get resolvedEmail => resolvedTarget(email, isEmail: true);
  String? get resolvedLinkedIn => resolvedTarget(linkedInUrl);
  String? get resolvedGithub => resolvedTarget(githubUrl);
  String? get resolvedPortfolio => resolvedTarget(portfolioUrl);
}

class ServiceItem {
  const ServiceItem({
    required this.icon,
    required this.titleAr,
    required this.titleEn,
  });

  final IconData icon;
  final String titleAr;
  final String titleEn;

  String title(bool isAr) => isAr ? titleAr : titleEn;
}

class ServiceSubGroup {
  const ServiceSubGroup({
    required this.titleAr,
    required this.titleEn,
    required this.items,
  });

  final String titleAr;
  final String titleEn;
  final List<ServiceItem> items;

  String title(bool isAr) => isAr ? titleAr : titleEn;
}

class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.indexLabel,
    required this.icon,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.gradientColors,
    this.isPrimary = false,
    this.subGroups = const [],
    this.items = const [],
  });

  final String id;
  final String indexLabel;
  final IconData icon;
  final String titleAr;
  final String titleEn;
  final String subtitleEn;
  final String descriptionAr;
  final String descriptionEn;
  final List<Color> gradientColors;
  final bool isPrimary;
  final List<ServiceSubGroup> subGroups;
  final List<ServiceItem> items;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String description(bool isAr) => isAr ? descriptionAr : descriptionEn;

  int get serviceCount =>
      subGroups.fold<int>(0, (sum, g) => sum + g.items.length) + items.length;
}

/// Complete catalog of Eng. Omair Alattab's 4 categories and 46 technical services.
const developerServiceCategories = <ServiceCategory>[
  ServiceCategory(
    id: 'cybersecurity',
    indexLabel: '01',
    icon: Icons.security_rounded,
    titleAr: 'الأمن السيبراني',
    titleEn: 'Cybersecurity',
    subtitleEn: 'Cybersecurity & Defensive Operations',
    descriptionAr:
        'تقييم شامل للأمان، اختبار الاختراق، تحليل البرمجيات الخبيثة، التحقيق الجنائي الرقمي، وعمليات الدفاع والمراقبة.',
    descriptionEn:
        'End-to-end security assessment, penetration testing, malware analysis, digital forensics, and SOC defense.',
    gradientColors: [Color(0xFFD62976), Color(0xFF962FBF), Color(0xFF4F5BD5)],
    isPrimary: true,
    subGroups: [
      ServiceSubGroup(
        titleAr: 'Security Assessment & Penetration Testing',
        titleEn: 'Security Assessment & Penetration Testing',
        items: [
          ServiceItem(
            icon: Icons.bug_report_rounded,
            titleAr: 'اختبار الاختراق (Penetration Testing)',
            titleEn: 'Penetration Testing',
          ),
          ServiceItem(
            icon: Icons.language_rounded,
            titleAr: 'اختبار أمان تطبيقات الويب (Web Application Security)',
            titleEn: 'Web Application Security',
          ),
          ServiceItem(
            icon: Icons.phone_android_rounded,
            titleAr: 'اختبار أمان تطبيقات الموبايل (Mobile Application Security)',
            titleEn: 'Mobile Application Security',
          ),
          ServiceItem(
            icon: Icons.policy_rounded,
            titleAr: 'تقييم الثغرات الأمنية (Vulnerability Assessment)',
            titleEn: 'Vulnerability Assessment',
          ),
          ServiceItem(
            icon: Icons.hub_rounded,
            titleAr: 'أمن الشبكات والبنية التحتية (Network Security)',
            titleEn: 'Network & Infrastructure Security',
          ),
          ServiceItem(
            icon: Icons.gpp_good_rounded,
            titleAr: 'تأمين الخوادم والأنظمة (Security Hardening)',
            titleEn: 'Server & System Security Hardening',
          ),
        ],
      ),
      ServiceSubGroup(
        titleAr: 'Reverse Engineering & Malware Analysis',
        titleEn: 'Reverse Engineering & Malware Analysis',
        items: [
          ServiceItem(
            icon: Icons.memory_rounded,
            titleAr: 'الهندسة العكسية للبرمجيات (Reverse Engineering)',
            titleEn: 'Software Reverse Engineering',
          ),
          ServiceItem(
            icon: Icons.coronavirus_rounded,
            titleAr: 'تحليل البرمجيات الخبيثة (Malware Analysis)',
            titleEn: 'Malware Analysis',
          ),
          ServiceItem(
            icon: Icons.code_off_rounded,
            titleAr: 'التحليل الساكن للبرمجيات الخبيثة (Static Analysis)',
            titleEn: 'Static Malware Analysis',
          ),
          ServiceItem(
            icon: Icons.biotech_rounded,
            titleAr: 'التحليل الديناميكي للبرمجيات الخبيثة (Dynamic Analysis)',
            titleEn: 'Dynamic Malware Analysis',
          ),
          ServiceItem(
            icon: Icons.data_object_rounded,
            titleAr: 'تحليل الملفات التنفيذية (Binary Analysis)',
            titleEn: 'Binary File Analysis',
          ),
        ],
      ),
      ServiceSubGroup(
        titleAr: 'Digital Forensics & Incident Response',
        titleEn: 'Digital Forensics & Incident Response',
        items: [
          ServiceItem(
            icon: Icons.fingerprint_rounded,
            titleAr: 'التحقيق الجنائي الرقمي (Digital Forensics)',
            titleEn: 'Digital Forensics',
          ),
          ServiceItem(
            icon: Icons.manage_search_rounded,
            titleAr: 'جمع وتحليل الأدلة الرقمية (Digital Evidence Analysis)',
            titleEn: 'Digital Evidence Collection & Analysis',
          ),
          ServiceItem(
            icon: Icons.fact_check_rounded,
            titleAr: 'التحقيق في الحوادث الأمنية (Incident Investigation)',
            titleEn: 'Security Incident Investigation',
          ),
          ServiceItem(
            icon: Icons.emergency_rounded,
            titleAr: 'الاستجابة للحوادث الأمنية (Incident Response)',
            titleEn: 'Security Incident Response',
          ),
          ServiceItem(
            icon: Icons.travel_explore_rounded,
            titleAr: 'تحليل التهديدات السيبرانية (Threat Analysis)',
            titleEn: 'Cyber Threat Analysis',
          ),
        ],
      ),
      ServiceSubGroup(
        titleAr: 'SOC & Defensive Security',
        titleEn: 'SOC & Defensive Security',
        items: [
          ServiceItem(
            icon: Icons.support_agent_rounded,
            titleAr: 'محلل مركز العمليات الأمنية (SOC Analyst)',
            titleEn: 'SOC Analyst Operations',
          ),
          ServiceItem(
            icon: Icons.monitor_heart_rounded,
            titleAr: 'مراقبة الأحداث الأمنية (Security Monitoring)',
            titleEn: 'Security Event Monitoring',
          ),
          ServiceItem(
            icon: Icons.notification_important_rounded,
            titleAr: 'تحليل التنبيهات الأمنية (Security Alert Analysis)',
            titleEn: 'Security Alert Triage & Analysis',
          ),
          ServiceItem(
            icon: Icons.receipt_long_rounded,
            titleAr: 'تحليل سجلات الأنظمة (Log Analysis)',
            titleEn: 'System Log Analysis',
          ),
          ServiceItem(
            icon: Icons.analytics_rounded,
            titleAr: 'مراقبة وتحليل أنظمة SIEM',
            titleEn: 'SIEM Monitoring & Analysis',
          ),
          ServiceItem(
            icon: Icons.radar_rounded,
            titleAr: 'استخبارات التهديدات السيبرانية (Threat Intelligence)',
            titleEn: 'Cyber Threat Intelligence',
          ),
        ],
      ),
    ],
  ),
  ServiceCategory(
    id: 'software-web',
    indexLabel: '02',
    icon: Icons.web_rounded,
    titleAr: 'تطوير البرمجيات ومواقع الويب',
    titleEn: 'Software & Web Development',
    subtitleEn: 'Software & Web Development',
    descriptionAr:
        'تصميم وبناء مواقع وأنظمة ويب حديثة وآمنة، واجهات برمجة API، قواعد بيانات، ولوحات تحكم احترافية.',
    descriptionEn:
        'Modern, secure websites, custom web systems, backend APIs, databases, and admin dashboards.',
    gradientColors: [Color(0xFF962FBF), Color(0xFF4F5BD5)],
    items: [
      ServiceItem(
        icon: Icons.public_rounded,
        titleAr: 'تطوير مواقع الويب الاحترافية',
        titleEn: 'Professional Website Development',
      ),
      ServiceItem(
        icon: Icons.web_asset_rounded,
        titleAr: 'تطوير تطبيقات الويب (Web Applications)',
        titleEn: 'Web Applications Development',
      ),
      ServiceItem(
        icon: Icons.developer_board_rounded,
        titleAr: 'تطوير الأنظمة والبرمجيات المخصصة',
        titleEn: 'Custom Systems & Software',
      ),
      ServiceItem(
        icon: Icons.design_services_rounded,
        titleAr: 'تصميم واجهات المستخدم وتجربة المستخدم (UI/UX)',
        titleEn: 'UI/UX Design',
      ),
      ServiceItem(
        icon: Icons.dns_rounded,
        titleAr: 'تطوير الأنظمة الخلفية (Backend Development)',
        titleEn: 'Backend Development',
      ),
      ServiceItem(
        icon: Icons.api_rounded,
        titleAr: 'تطوير واجهات برمجة التطبيقات (API Development)',
        titleEn: 'API Development',
      ),
      ServiceItem(
        icon: Icons.storage_rounded,
        titleAr: 'تصميم وإدارة قواعد البيانات',
        titleEn: 'Database Design & Management',
      ),
      ServiceItem(
        icon: Icons.dashboard_customize_rounded,
        titleAr: 'تطوير لوحات التحكم الإدارية (Admin Dashboards)',
        titleEn: 'Admin Dashboards Development',
      ),
    ],
  ),
  ServiceCategory(
    id: 'mobile-dev',
    indexLabel: '03',
    icon: Icons.smartphone_rounded,
    titleAr: 'تطوير تطبيقات الموبايل',
    titleEn: 'Mobile Application Development',
    subtitleEn: 'Mobile Application Development',
    descriptionAr:
        'بناء تطبيقات Android وiOS متعددة المنصات باستخدام Flutter بأداء عالٍ وواجهات عصرية متكاملة.',
    descriptionEn:
        'High-performance Android, iOS, and cross-platform Flutter apps with polished interfaces and API integration.',
    gradientColors: [Color(0xFFFA7E1E), Color(0xFFD62976)],
    items: [
      ServiceItem(
        icon: Icons.android_rounded,
        titleAr: 'تطوير تطبيقات Android',
        titleEn: 'Android App Development',
      ),
      ServiceItem(
        icon: Icons.apple_rounded,
        titleAr: 'تطوير تطبيقات iOS',
        titleEn: 'iOS App Development',
      ),
      ServiceItem(
        icon: Icons.devices_rounded,
        titleAr: 'تطوير تطبيقات متعددة المنصات (Cross-Platform)',
        titleEn: 'Cross-Platform App Development',
      ),
      ServiceItem(
        icon: Icons.flutter_dash_rounded,
        titleAr: 'تطوير التطبيقات باستخدام Flutter',
        titleEn: 'Flutter App Development',
      ),
      ServiceItem(
        icon: Icons.palette_rounded,
        titleAr: 'تصميم واجهات تطبيقات الموبايل',
        titleEn: 'Mobile UI Design',
      ),
      ServiceItem(
        icon: Icons.sync_alt_rounded,
        titleAr: 'ربط التطبيقات بالخوادم وواجهات API',
        titleEn: 'Backend & API Integration',
      ),
      ServiceItem(
        icon: Icons.speed_rounded,
        titleAr: 'تحسين أداء التطبيقات وصيانتها',
        titleEn: 'Performance Optimization & Maintenance',
      ),
      ServiceItem(
        icon: Icons.business_center_rounded,
        titleAr: 'بناء تطبيقات مخصصة للأعمال والخدمات',
        titleEn: 'Custom Business & Service Apps',
      ),
    ],
  ),
  ServiceCategory(
    id: 'ai',
    indexLabel: '04',
    icon: Icons.auto_awesome_rounded,
    titleAr: 'الذكاء الاصطناعي',
    titleEn: 'Artificial Intelligence',
    subtitleEn: 'Artificial Intelligence & Smart Tools',
    descriptionAr:
        'حلول ذكاء اصطناعي مبتكرة، وكلاء أذكياء، أتمتة، دمج نماذج LLM، وأدوات ذكية للأمن السيبراني.',
    descriptionEn:
        'Innovative AI solutions, autonomous agents, chatbots, LLM integration, automation, and smart security tools.',
    gradientColors: [Color(0xFFFEDA75), Color(0xFFFA7E1E), Color(0xFFD62976)],
    items: [
      ServiceItem(
        icon: Icons.psychology_rounded,
        titleAr: 'تطوير حلول الذكاء الاصطناعي (AI Solutions)',
        titleEn: 'AI Solutions Development',
      ),
      ServiceItem(
        icon: Icons.smart_toy_rounded,
        titleAr: 'بناء الوكلاء الأذكياء (AI Agents)',
        titleEn: 'AI Agents Engineering',
      ),
      ServiceItem(
        icon: Icons.chat_bubble_outline_rounded,
        titleAr: 'تطوير المساعدات الذكية (AI Chatbots)',
        titleEn: 'AI Chatbots & Assistants',
      ),
      ServiceItem(
        icon: Icons.bolt_rounded,
        titleAr: 'أتمتة العمليات باستخدام الذكاء الاصطناعي (AI Automation)',
        titleEn: 'AI Process Automation',
      ),
      ServiceItem(
        icon: Icons.hub_outlined,
        titleAr: 'دمج نماذج الذكاء الاصطناعي (LLM Integration)',
        titleEn: 'LLM Integration',
      ),
      ServiceItem(
        icon: Icons.apps_rounded,
        titleAr: 'تطوير تطبيقات مدعومة بالذكاء الاصطناعي',
        titleEn: 'AI-Powered Applications',
      ),
      ServiceItem(
        icon: Icons.query_stats_rounded,
        titleAr: 'تحليل البيانات باستخدام تقنيات الذكاء الاصطناعي',
        titleEn: 'AI Data Analytics',
      ),
      ServiceItem(
        icon: Icons.shield_rounded,
        titleAr: 'تطوير أدوات ذكية للأمن السيبراني',
        titleEn: 'Intelligent Cybersecurity Tools',
      ),
    ],
  ),
];

int get totalDeveloperServicesCount =>
    developerServiceCategories.fold<int>(0, (sum, c) => sum + c.serviceCount);
