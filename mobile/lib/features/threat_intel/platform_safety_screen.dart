import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../state/app_controller.dart';
import 'platform_safety_repository.dart';
import 'threat_intel_models.dart';
import 'threat_radar_controller.dart';

/// Clean, extensible platform badge using monogram fallback until a finalized
/// licensed social-media icon library is supplied.
class PlatformBadgeWidget extends StatelessWidget {
  const PlatformBadgeWidget({
    super.key,
    required this.platform,
    this.size = 44,
  });

  final SocialPlatformGuide platform;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: platform.accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: platform.accentColor.withValues(alpha: 0.38)),
      ),
      child: platform.iconAsset != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(size * 0.25),
              child: Image.asset(
                platform.iconAsset!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => _monogram(),
              ),
            )
          : _monogram(),
    );
  }

  Widget _monogram() => Center(
        child: Text(
          platform.monogram,
          style: TextStyle(
            color: platform.accentColor,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.34,
          ),
        ),
      );
}

/// Dedicated **Social Platform Safety Center (مركز أمان منصات التواصل)** and
/// **Women's Digital Safety Resources** screen.
class PlatformSafetyScreen extends StatelessWidget {
  const PlatformSafetyScreen({
    super.key,
    required this.appController,
    this.radarController,
    this.onOpenSectionSlug,
  });

  final AppController appController;
  final ThreatRadarController? radarController;
  final ValueChanged<String>? onOpenSectionSlug;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final listenable = radarController != null
        ? Listenable.merge([appController, radarController!])
        : appController;

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final s = appController.strings;
        final isAr = appController.isAr;
        final selected = radarController?.personalization.selectedPlatforms
                .map((e) => e.toLowerCase())
                .toSet() ??
            const <String>{};

        final ordered = [...PlatformSafetyRepository.platforms]..sort((a, b) {
            final aSel = selected.contains(a.id) ? 1 : 0;
            final bSel = selected.contains(b.id) ? 1 : 0;
            return bSel.compareTo(aSel);
          });

        return Scaffold(
          appBar: AppBar(title: Text(s.p5PlatformSafetyTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.p5PlatformSafetySubtitle,
                      style: TextStyle(color: p.text, fontSize: 12.8, height: 1.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.p5PlatformIconNote,
                      style: TextStyle(color: p.sub, fontSize: 11.4, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 10 Social Platforms
              for (final plat in ordered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ScaleTap(
                    onTap: () {
                      Navigator.of(context).push(
                        FadeSlideRoute<void>(
                          builder: (_) => _PlatformDetailScreen(
                            platform: plat,
                            appController: appController,
                            onOpenSectionSlug: onOpenSectionSlug,
                          ),
                        ),
                      );
                    },
                    child: NexaryxCard(
                      padding: const EdgeInsets.all(13),
                      borderColor: selected.contains(plat.id)
                          ? p.gold.withValues(alpha: 0.55)
                          : p.line,
                      child: Row(
                        children: [
                          PlatformBadgeWidget(platform: plat, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        plat.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context).textTheme.titleSmall,
                                      ),
                                    ),
                                    if (selected.contains(plat.id)) ...[
                                      const SizedBox(width: 6),
                                      Icon(Icons.star_rounded, size: 15, color: p.gold),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  plat.tagline(isAr),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                            color: p.sub,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Women's Digital Safety Resources (StopNCII & Take It Down)
              const SizedBox(height: 16),
              Text(s.p5WomensSafetyTitle, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              NexaryxCard(
                padding: const EdgeInsets.all(13),
                borderColor: p.optional.withValues(alpha: 0.45),
                child: Text(
                  s.p5WomensSafetyDisclaimer,
                  style: TextStyle(color: p.sub, fontSize: 12, height: 1.5),
                ),
              ),
              const SizedBox(height: 10),
              for (final res in PlatformSafetyRepository.womensSafetyResources)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NexaryxCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: p.stroke,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(res.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.gold)),
                        const SizedBox(height: 4),
                        Text(res.eligibility(isAr), style: TextStyle(color: p.text, fontSize: 12.4, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(res.description(isAr), style: TextStyle(color: p.sub, fontSize: 12.4, height: 1.5)),
                        const SizedBox(height: 6),
                        Text(res.privacyNote(isAr), style: TextStyle(color: p.essential, fontSize: 12, height: 1.45)),
                        const SizedBox(height: 6),
                        Text(res.limitation(isAr), style: TextStyle(color: p.sub, fontSize: 11.6, height: 1.45)),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await LinkLauncher.openExternal(res.officialUrl);
                            if (!ok && context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
                            }
                          },
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: Text(s.p5OpenSource),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PlatformDetailScreen extends StatelessWidget {
  const _PlatformDetailScreen({
    required this.platform,
    required this.appController,
    this.onOpenSectionSlug,
  });

  final SocialPlatformGuide platform;
  final AppController appController;
  final ValueChanged<String>? onOpenSectionSlug;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final isAr = appController.isAr;

    return Scaffold(
      appBar: AppBar(title: Text(platform.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          NexaryxCard(
            padding: const EdgeInsets.all(16),
            borderColor: p.stroke,
            child: Row(
              children: [
                PlatformBadgeWidget(platform: platform, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(platform.name, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(platform.tagline(isAr), style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.4)),
                      const SizedBox(height: 4),
                      Text(s.p5VerifiedLabel(platform.lastReviewedDate), style: TextStyle(color: p.gold, fontSize: 11.2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (platform.importantNote(isAr) != null) ...[
            const SizedBox(height: 12),
            NexaryxCard(
              padding: const EdgeInsets.all(13),
              borderColor: p.optional.withValues(alpha: 0.55),
              child: Text(
                platform.importantNote(isAr)!,
                style: TextStyle(color: p.text, fontSize: 12.4, height: 1.5),
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final sec in platform.sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(sec.icon, color: platform.accentColor, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(sec.title(isAr), style: Theme.of(context).textTheme.titleSmall)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final b in sec.bullets(isAr))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('• ', style: TextStyle(color: platform.accentColor, fontWeight: FontWeight.w800)),
                            Expanded(child: Text(b, style: TextStyle(color: p.text, fontSize: 12.8, height: 1.5))),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => LinkLauncher.openExternal(platform.officialHelpUrl),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(s.p5OpenSource),
              ),
              for (final slug in platform.relatedLessonSlugs)
                if (onOpenSectionSlug != null)
                  OutlinedButton.icon(
                    onPressed: () => onOpenSectionSlug!(slug),
                    icon: const Icon(Icons.menu_book_outlined, size: 16),
                    label: Text(slug),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
