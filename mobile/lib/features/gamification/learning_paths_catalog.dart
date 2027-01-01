import 'package:flutter/material.dart';

import 'gamification_models.dart';

/// Maps ALL 12 existing content sections (258 real lessons) into 6 coherent,
/// non-overlapping learning pathways — zero deletion, zero duplication.
class LearningPathsCatalog {
  const LearningPathsCatalog._();

  static const List<LearningPath> all = [
    LearningPath(
      id: 'fundamentals',
      order: 1,
      titleAr: 'أساسيات الأمان الرقمي',
      titleEn: 'Digital Safety Fundamentals',
      descriptionAr: 'تأمين هاتفكِ الذكي والحماية المادية اليومية لأجهزتكِ.',
      descriptionEn: 'Securing your smartphone and everyday physical device safety.',
      sectionSlugs: ['mobile-devices', 'physical-security'],
      icon: Icons.phonelink_lock_rounded,
    ),
    LearningPath(
      id: 'account-privacy',
      order: 2,
      titleAr: 'أمان الحسابات والخصوصية',
      titleEn: 'Account Security and Privacy',
      descriptionAr: 'كلمات المرور، المصادقة الثنائية، وحماية بياناتكِ المالية.',
      descriptionEn: 'Passwords, multi-factor authentication, and financial privacy.',
      sectionSlugs: ['authentication', 'personal-finance'],
      icon: Icons.key_rounded,
    ),
    LearningPath(
      id: 'social-media',
      order: 3,
      titleAr: 'حماية التواصل الاجتماعي',
      titleEn: 'Social Media Protection',
      descriptionAr: 'إعدادات الخصوصية في المنصات الاجتماعية والتصفح الآمن.',
      descriptionEn: 'Social account privacy settings and safer web browsing.',
      sectionSlugs: ['social-media', 'web-browsing'],
      icon: Icons.public_rounded,
    ),
    LearningPath(
      id: 'phishing-scams',
      order: 4,
      titleAr: 'التصيّد والاحتيال الإلكتروني',
      titleEn: 'Phishing and Online Scams',
      descriptionAr: 'اكتشاف رسائل البريد المشبوهة وأساليب الهندسة الاجتماعية.',
      descriptionEn: 'Spotting deceptive emails and social engineering tactics.',
      sectionSlugs: ['email', 'human-aspect'],
      icon: Icons.mark_email_read_outlined,
    ),
    LearningPath(
      id: 'safe-communication',
      order: 5,
      titleAr: 'التواصل الرقمي الآمن',
      titleEn: 'Safe Digital Communication',
      descriptionAr: 'المراسلات المشفرة وأمان شبكات Wi-Fi والاتصال.',
      descriptionEn: 'Encrypted messaging and safe Wi-Fi / network habits.',
      sectionSlugs: ['messaging', 'networks'],
      icon: Icons.wifi_protected_setup_rounded,
    ),
    LearningPath(
      id: 'advanced-awareness',
      order: 6,
      titleAr: 'الوعي السيبراني المتقدم',
      titleEn: 'Advanced Cybersecurity Awareness',
      descriptionAr: 'تأمين الحواسيب الشخصية وأجهزة المنزل الذكي بعمق.',
      descriptionEn: 'Hardening personal computers and smart home devices.',
      sectionSlugs: ['personal-computers', 'smart-home'],
      icon: Icons.security_rounded,
    ),
  ];
}
