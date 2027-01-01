import 'package:flutter/material.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'basirah_controller.dart';

/// Home Dashboard activation card for BASIRAH AI (`بصيرة`).
///
/// Renders a luminous gradient active card when verified, or an inviting setup
/// card when not yet configured — never opens a broken chat screen.
class BasirahActivationCard extends StatelessWidget {
  const BasirahActivationCard({
    super.key,
    required this.basirahController,
    required this.onOpenChat,
    required this.onOpenSettings,
  });

  final BasirahController basirahController;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: basirahController,
      builder: (context, _) {
        if (!basirahController.cardEnabled) {
          return const SizedBox.shrink();
        }
        final p = NexaryxPalette.of(context);
        final t = CyberelleSurfaceTokens.of(context);
        final s = basirahController.appController.strings;
        final isReady = basirahController.isReady;
        final model = basirahController.selectedModel;

        if (isReady && model != null) {
          final heroColors = [p.goldDeep, p.gold, p.goldBright];
          final onHero = ThemeContrast.bestOnColor(p.gold);
          final onHeroChipBg = ThemeContrast.relativeLuminance(onHero) > 0.5
              ? Colors.black.withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: 0.45);
          final onHeroBorder = onHero.withValues(alpha: 0.30);
          return ScaleTap(
            onTap: onOpenChat,
            child: NexaryxCard(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: heroColors,
              ),
              borderColor: Colors.transparent,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: onHero.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: onHeroBorder),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: onHero,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  s.basirahTitle,
                                  style: TextStyle(
                                    fontFamily: NexaryxTheme.displayFontOf(context),
                                    color: onHero,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: onHeroChipBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: p.essential,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        s.basirahOnlineLabel,
                                        style: TextStyle(
                                          color: onHero,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              s.basirahCardSubtitle,
                              style: TextStyle(
                                color: onHero.withValues(alpha: 0.92),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.basirahTagline,
                    style: TextStyle(
                      color: onHero.withValues(alpha: 0.9),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: onHero.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: onHeroBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.memory_rounded,
                              size: 13.5,
                              color: onHero,
                            ),
                            const SizedBox(width: 5),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 165),
                              child: Text(
                                model.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: onHero,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.panel,
                          foregroundColor: p.gold,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        onPressed: onOpenChat,
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                        label: Text(
                          s.basirahStartChat,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        // Unconfigured / unverified setup prompt card
        return ScaleTap(
          onTap: onOpenSettings,
          child: NexaryxCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [t.cardAccentStart, t.cardAccentEnd],
            ),
            borderColor: p.stroke,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradientMedallion(
                      icon: Icons.auto_awesome_rounded,
                      colors: p.brandGradient,
                      size: 46,
                      iconSize: 23,
                      radius: 14,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                s.basirahTitle,
                                style: TextStyle(
                                  fontFamily: NexaryxTheme.displayFontOf(context),
                                  color: p.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16.5,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: p.panel.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: p.stroke),
                                ),
                                child: Text(
                                  s.basirahNotConfiguredLabel,
                                  style: TextStyle(
                                    color: p.sub,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            s.basirahSetupPromptBody,
                            style: TextStyle(
                              color: p.sub,
                              fontSize: 12.5,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.icon(
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: Text(s.basirahSetupCta),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
