import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/presentation/avatar_catalog.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';

/// Step 3 of Onboarding — optional non-portrait illustrated cybersecurity
/// avatar badge picker. Can be skipped to keep the official CYBERELLE logo.
class OnboardingAvatarStep extends StatelessWidget {
  const OnboardingAvatarStep({
    super.key,
    required this.strings,
    required this.isAr,
    required this.selectedAvatarId,
    required this.onSelectAvatar,
  });

  final AppStrings strings;
  final bool isAr;
  final String? selectedAvatarId;
  final ValueChanged<String?> onSelectAvatar;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: CyberelleAvatarBadge(
              avatarPresetId: selectedAvatarId,
              radius: 40,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            strings.obAvatarTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.displayFontOf(context),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            strings.obAvatarSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 13.2,
              color: p.sub,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),

          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 460
                  ? 4
                  : (constraints.maxWidth >= 260 ? 2 : 1);
              const spacing = 10.0;
              final itemW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final preset in AvatarCatalog.presets)
                    SizedBox(
                      width: itemW,
                      child: Semantics(
                        button: true,
                        selected: selectedAvatarId == preset.id,
                        label: preset.label(isAr),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: ValueKey('ob-avatar-${preset.id}'),
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => onSelectAvatar(preset.id),
                            child: AnimatedContainer(
                              duration: disableMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 190),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: p.panel,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selectedAvatarId == preset.id
                                      ? preset.gradient.first
                                      : p.line,
                                  width: selectedAvatarId == preset.id ? 2.2 : 1.0,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      CyberelleAvatarBadge(
                                        avatarPresetId: preset.id,
                                        radius: 26,
                                      ),
                                      if (selectedAvatarId == preset.id)
                                        PositionedDirectional(
                                          bottom: -2,
                                          end: -2,
                                          child: Container(
                                            width: 19,
                                            height: 19,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: preset.gradient.first,
                                              border: Border.all(
                                                color: p.panel,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    preset.label(isAr),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.labelFontOf(context),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: p.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              key: const ValueKey('ob-avatar-skip'),
              onPressed: () => onSelectAvatar(null),
              icon: Icon(
                selectedAvatarId == null
                    ? Icons.check_circle_rounded
                    : Icons.restart_alt_rounded,
                size: 17,
                color: p.sub,
              ),
              label: Text(
                strings.obAvatarSkip,
                style: TextStyle(
                  color: p.sub,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
