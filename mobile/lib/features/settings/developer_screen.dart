import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'developer_services_data.dart';

/// Premium Developer Profile & Professional Services page for Eng. Omair Alattab.
class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({
    super.key,
    required this.controller,
    this.contactConfig = DeveloperContactConfig.defaults,
    this.onOpenUrl,
  });

  final AppController controller;
  final DeveloperContactConfig contactConfig;
  final Future<bool> Function(String url)? onOpenUrl;

  @override
  State<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends State<DeveloperScreen> {
  // Primary specialization (Cybersecurity) starts expanded to lead the page
  final Set<String> _expandedIds = {'cybersecurity'};

  void _toggleCategory(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_expandedIds.add(id)) {
        _expandedIds.remove(id);
      }
    });
  }

  Future<void> _handleOpenUrl(String url) async {
    final opener = widget.onOpenUrl ?? LinkLauncher.openExternal;
    final ok = await opener(url);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.strings.openLinkFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = widget.controller.strings;
    final isAr = widget.controller.isAr;

    return Scaffold(
      appBar: AppBar(title: Text(s.meetDeveloper)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          // 1. Personal Identity Hero Section
          StaggeredEntrance(
            index: 0,
            child: _ProfileHeroCard(
              isAr: isAr,
              eyebrow: s.devEyebrow,
              name: isAr ? 'م. عمير العطاب' : 'Omair Alattab',
              title: isAr
                  ? 'خبير الأمن السيبراني واختبار الاختراق'
                  : 'Cybersecurity & Penetration Testing Specialist',
              bio: isAr
                  ? 'متخصص في الأمن السيبراني وتطوير الحلول التقنية، أهتم بحماية الأنظمة الرقمية وتحليل التهديدات الأمنية، إلى جانب تصميم وتطوير التطبيقات والمواقع الإلكترونية وبناء حلول مبتكرة باستخدام تقنيات الذكاء الاصطناعي.'
                  : 'Cybersecurity specialist and technology developer focused on protecting digital systems, analyzing security threats, designing and building web and mobile applications, and crafting innovative AI-powered solutions.',
              totalServices: totalDeveloperServicesCount,
              categoriesCount: developerServiceCategories.length,
            ),
          ),
          const SizedBox(height: 24),

          // 2. Services Section Heading
          StaggeredEntrance(
            index: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GradientMedallion(
                        icon: Icons.layers_rounded,
                        colors: p.brandGradient,
                        size: 38,
                        iconSize: 20,
                        radius: 12,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isAr ? 'خدماتي التقنية' : 'Technical Services',
                          style: TextStyle(
                            fontFamily: NexaryxTheme.displayFontOf(context),
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: p.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'حلول تقنية متكاملة تجمع بين الأمن والإبداع والابتكار.'
                        : 'Integrated technology solutions combining security, creativity, and innovation.',
                    style: TextStyle(
                      color: p.sub,
                      fontSize: 13.8,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 3. Four Expandable Service Category Cards
          for (var i = 0; i < developerServiceCategories.length; i++) ...[
            StaggeredEntrance(
              index: 2 + i,
              child: _ServiceCategoryCard(
                category: developerServiceCategories[i],
                isAr: isAr,
                expanded: _expandedIds.contains(developerServiceCategories[i].id),
                onToggle: () => _toggleCategory(developerServiceCategories[i].id),
              ),
            ),
            const SizedBox(height: 14),
          ],

          const SizedBox(height: 10),

          // 4. Professional Contact Section
          StaggeredEntrance(
            index: 6,
            child: _ContactSectionCard(
              isAr: isAr,
              config: widget.contactConfig,
              onOpenUrl: _handleOpenUrl,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.isAr,
    required this.eyebrow,
    required this.name,
    required this.title,
    required this.bio,
    required this.totalServices,
    required this.categoriesCount,
  });

  final bool isAr;
  final String eyebrow;
  final String name;
  final String title;
  final String bio;
  final int totalServices;
  final int categoriesCount;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: p.stroke, width: 1.2),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: p.glowA.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : [
                BoxShadow(
                  color: p.deepPurple.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: AuroraBackdrop(
        borderRadius: 26,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
          child: Column(
            children: [
              // Avatar inside Instagram-inspired gradient ring with shield badge
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: p.brandGradient,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: p.gold.withValues(alpha: 0.30),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.panel,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/omair-alattab.webp',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: p.softGradient,
                            ),
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            size: 52,
                            color: p.deepPurple,
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 2,
                    end: 2,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: p.brandGradient),
                        border: Border.all(color: p.panel, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Text(
                eyebrow,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: NexaryxTheme.labelFontOf(context),
                  color: p.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: isAr ? 0 : 1.1,
                ),
              ),
              const SizedBox(height: 6),

              // Exact Developer Name
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: NexaryxTheme.displayFontOf(context),
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),

              // Exact Professional Title Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: p.panel.withValues(alpha: isDark ? 0.65 : 0.88),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.stroke),
                ),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.labelFontOf(context),
                    color: p.gold,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Exact Professional Bio
              Text(
                bio,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: NexaryxTheme.bodyFontOf(context),
                  color: p.text.withValues(alpha: isDark ? 0.88 : 0.82),
                  fontSize: 14,
                  height: 1.75,
                ),
              ),
              const SizedBox(height: 16),

              // Quick Highlights
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MiniStatChip(
                    icon: Icons.verified_outlined,
                    label: isAr ? '$totalServices خدمة تقنية' : '$totalServices services',
                  ),
                  _MiniStatChip(
                    icon: Icons.category_outlined,
                    label: isAr ? '$categoriesCount مجالات رئيسية' : '$categoriesCount domains',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: p.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: p.gold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.labelFontOf(context),
                color: p.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCategoryCard extends StatelessWidget {
  const _ServiceCategoryCard({
    required this.category,
    required this.isAr,
    required this.expanded,
    required this.onToggle,
  });

  final ServiceCategory category;
  final bool isAr;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    final isPrimary = category.isPrimary;
    final accent = category.gradientColors.first;
    final count = category.serviceCount;
    final countLabel = isAr
        ? (count >= 11 ? '$count خدمة' : '$count خدمات')
        : '$count services';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: isPrimary
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        p.panel,
                        const Color(0xFF28133D),
                      ]
                    : [
                        p.panel,
                        const Color(0xFFFFF1F8),
                      ],
              )
            : null,
        color: isPrimary ? null : p.panel,
        border: Border.all(
          color: expanded || isPrimary ? accent.withValues(alpha: isPrimary ? 0.55 : 0.4) : p.line,
          width: isPrimary ? 1.5 : 1.0,
        ),
        boxShadow: isPrimary
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: isDark ? 0.24 : 0.14),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ]
            : (isDark
                ? const []
                : [
                    BoxShadow(
                      color: p.deepPurple.withValues(alpha: 0.045),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top gradient accent bar for the primary Cybersecurity category
          if (isPrimary)
            Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: category.gradientColors),
              ),
            ),

          // Expandable Header
          Semantics(
            button: true,
            label: category.title(isAr),
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GradientMedallion(
                          icon: category.icon,
                          colors: category.gradientColors,
                          size: isPrimary ? 50 : 44,
                          iconSize: isPrimary ? 25 : 22,
                          radius: 15,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    category.indexLabel,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.englishFont,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                    ),
                                  ),
                                  if (isPrimary)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: category.gradientColors,
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        isAr ? 'التخصص الرئيسي' : 'Primary Focus',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      countLabel,
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                category.title(isAr),
                                style: TextStyle(
                                  fontFamily: NexaryxTheme.displayFontOf(context),
                                  fontSize: isPrimary ? 18 : 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  category.subtitleEn,
                                  style: TextStyle(
                                    fontFamily: NexaryxTheme.englishFont,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.sub,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: p.surface.withValues(alpha: 0.85),
                              border: Border.all(color: p.line),
                            ),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: accent,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      category.description(isAr),
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 13,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Smooth Expand / Collapse Body
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Divider(color: p.line, height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var g = 0; g < category.subGroups.length; g++) ...[
                              if (g > 0) const SizedBox(height: 14),
                              _SubGroupHeader(
                                title: category.subGroups[g].title(isAr),
                                accent: accent,
                              ),
                              const SizedBox(height: 8),
                              for (final item in category.subGroups[g].items)
                                _ServiceTile(
                                  item: item,
                                  isAr: isAr,
                                  accent: accent,
                                ),
                            ],
                            for (final item in category.items)
                              _ServiceTile(
                                item: item,
                                isAr: isAr,
                                accent: accent,
                              ),
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _SubGroupHeader extends StatelessWidget {
  const _SubGroupHeader({
    required this.title,
    required this.accent,
  });

  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              title,
              style: TextStyle(
                fontFamily: NexaryxTheme.englishFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.item,
    required this.isAr,
    required this.accent,
  });

  final ServiceItem item;
  final bool isAr;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: p.brightness == Brightness.dark ? 0.65 : 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, size: 18, color: accent),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              item.title(isAr),
              style: TextStyle(
                fontFamily: NexaryxTheme.bodyFontOf(context),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: p.text,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactChannel {
  const _ContactChannel({
    required this.id,
    required this.label,
    required this.icon,
    required this.targetUrl,
    required this.colors,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? targetUrl;
  final List<Color> colors;

  bool get isConfigured => targetUrl != null;
}

class _ContactSectionCard extends StatelessWidget {
  const _ContactSectionCard({
    required this.isAr,
    required this.config,
    required this.onOpenUrl,
  });

  final bool isAr;
  final DeveloperContactConfig config;
  final Future<void> Function(String url) onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;

    final channels = [
      _ContactChannel(
        id: 'whatsapp',
        label: isAr ? 'واتساب' : 'WhatsApp',
        icon: Icons.chat_rounded,
        targetUrl: config.resolvedWhatsapp,
        colors: const [Color(0xFF10B981), Color(0xFF059669)],
      ),
      _ContactChannel(
        id: 'email',
        label: isAr ? 'البريد الإلكتروني' : 'Email',
        icon: Icons.email_rounded,
        targetUrl: config.resolvedEmail,
        colors: const [Color(0xFFFA7E1E), Color(0xFFD62976)],
      ),
      _ContactChannel(
        id: 'linkedin',
        label: isAr ? 'لينكدإن' : 'LinkedIn',
        icon: Icons.work_rounded,
        targetUrl: config.resolvedLinkedIn,
        colors: const [Color(0xFF4F5BD5), Color(0xFF3B82F6)],
      ),
      _ContactChannel(
        id: 'github',
        label: 'GitHub',
        icon: Icons.code_rounded,
        targetUrl: config.resolvedGithub,
        colors: p.brandGradient,
      ),
      _ContactChannel(
        id: 'portfolio',
        label: isAr ? 'الموقع الشخصي' : 'Personal Portfolio',
        icon: Icons.language_rounded,
        targetUrl: config.resolvedPortfolio,
        colors: const [Color(0xFF962FBF), Color(0xFFD62976)],
      ),
    ];

    return NexaryxCard(
      radius: 26,
      padding: const EdgeInsets.all(20),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [const Color(0xFF211235), p.panel]
            : [const Color(0xFFFFF4FA), p.panel],
      ),
      borderColor: p.stroke,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GradientMedallion(
                icon: Icons.handshake_rounded,
                colors: p.brandGradient,
                size: 46,
                iconSize: 23,
                radius: 14,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isAr ? 'لديك مشروع أو فكرة تقنية؟' : 'Have a project or tech idea?',
                  style: TextStyle(
                    fontFamily: NexaryxTheme.displayFontOf(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isAr
                ? 'دعنا نحول أفكارك إلى حلول تقنية مبتكرة وآمنة.'
                : "Let's turn your ideas into innovative and secure tech solutions.",
            style: TextStyle(
              color: p.sub,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 18),
          for (final ch in channels) ...[
            _ContactButtonTile(
              channel: ch,
              isAr: isAr,
              onTap: ch.isConfigured ? () => onOpenUrl(ch.targetUrl!) : null,
            ),
            if (ch.id != channels.last.id) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ContactButtonTile extends StatelessWidget {
  const _ContactButtonTile({
    required this.channel,
    required this.isAr,
    required this.onTap,
  });

  final _ContactChannel channel;
  final bool isAr;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final active = channel.isConfigured && onTap != null;

    final tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: active ? LinearGradient(colors: channel.colors) : null,
        color: active ? null : p.surface.withValues(alpha: 0.7),
        border: Border.all(
          color: active ? Colors.transparent : p.line,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: channel.colors.first.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: active
                  ? Colors.white.withValues(alpha: 0.22)
                  : p.track.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              channel.icon,
              size: 19,
              color: active ? Colors.white : p.sub,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              channel.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.labelFontOf(context),
                color: active ? Colors.white : p.sub,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (active)
            const Icon(Icons.open_in_new_rounded, size: 18, color: Colors.white)
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: p.track.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                isAr ? 'قريبًا' : 'Soon',
                style: TextStyle(
                  color: p.sub,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: active,
      label: channel.label,
      child: active ? ScaleTap(onTap: onTap, scale: 0.97, child: tile) : tile,
    );
  }
}
