import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../state/app_controller.dart';

class DeveloperScreen extends StatelessWidget {
  const DeveloperScreen({super.key, required this.controller});

  final AppController controller;

  static const _githubUrl = 'https://github.com/omairalattab503-web';

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final isAr = controller.isAr;

    final fields = [
      (
        Icons.memory_rounded,
        isAr ? 'تحليل البرمجيات' : 'Software analysis',
        isAr
            ? 'الهندسة العكسية وتحليل البرمجيات الخبيثة لفهم سلوكها.'
            : 'Reverse engineering and malware analysis to understand how programs behave.',
      ),
      (
        Icons.radar_rounded,
        isAr ? 'العمليات الأمنية والاستجابة للحوادث' : 'Security operations & incident response',
        isAr
            ? 'تحليل التنبيهات في مركز العمليات الأمنية (SOC)، والاستجابة للحوادث، والتحقيق الجنائي الرقمي.'
            : 'Alert triage as a SOC analyst, incident response and digital forensics.',
      ),
      (
        Icons.cloud_outlined,
        isAr ? 'السحابة والذكاء الاصطناعي والمخاطر' : 'Cloud, AI & risk',
        isAr
            ? 'هندسة البيئات السحابية وتأمينها، وأمن أنظمة الذكاء الاصطناعي، وإدارة المخاطر السيبرانية.'
            : 'Cloud engineering and security, AI security and cybersecurity risk management.',
      ),
      (
        Icons.code_rounded,
        isAr ? 'تطوير الويب وتطبيقات الهاتف' : 'Web & mobile development',
        isAr
            ? 'أهتم بتصميم واجهات تجعل أدوات الأمان سهلة الاستخدام على شاشات الكمبيوتر والهاتف.'
            : 'I design interfaces that make security tools easier to use on desktop and mobile.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(s.meetDeveloper)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.stroke),
              boxShadow: [
                BoxShadow(
                  color: p.glowA.withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: AuroraBackdrop(
              borderRadius: 24,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: p.heroGradient),
                      ),
                      child: const CircleAvatar(
                        radius: 56,
                        backgroundImage: AssetImage('assets/images/omair-alattab.webp'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.devEyebrow,
                      style: TextStyle(color: p.gold, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(s.devName, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      s.devRole,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.gold, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.devBio,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.sub, fontSize: 14, height: 1.65),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () async {
                        final ok = await LinkLauncher.openExternal(_githubUrl);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.openLinkFailed)),
                          );
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text(s.devGithub),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Specialty highlight card
          Card(
            color: p.tint,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: p.stroke),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.travel_explore_rounded, color: p.gold, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.devSpecialtyLabel, style: TextStyle(color: p.sub, fontSize: 12.5)),
                            Text(s.devSpecialtyTitle, style: Theme.of(context).textTheme.titleLarge),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(s.devSpecialtyBody, style: TextStyle(color: p.text, fontSize: 14, height: 1.65)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(s.devExpertiseTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (final field in fields) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.tint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.stroke),
                      ),
                      child: Icon(field.$1, color: p.gold, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(field.$2, style: Theme.of(context).textTheme.titleSmall),
                          const SizedBox(height: 4),
                          Text(field.$3, style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.55)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
