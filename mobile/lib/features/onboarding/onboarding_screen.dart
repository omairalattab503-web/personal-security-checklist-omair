import 'package:flutter/material.dart';

import '../../core/presentation/avatar_catalog.dart';
import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/adaptive_artwork_card.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../account/account_coordinator.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_intelligence_controller.dart';
import '../biometric/biometric_auth_controller.dart';
import '../biometric/cyber_guardian_screen.dart';
import '../gamification/gamification_controller.dart';
import '../protection/protection_controller.dart';
import '../shell/app_shell.dart';
import '../threat_intel/threat_radar_controller.dart';
import 'onboarding_account_step.dart';
import 'onboarding_avatar_step.dart';
import 'onboarding_personalization_step.dart';
import 'onboarding_theme_step.dart';

/// Phase 03 — Premium 6-step Personalized Onboarding Journey.
///
/// Steps:
/// - `0`: Welcome + Language Selection (inclusive common brand identity)
/// - `1`: Personalization (RAM-only temporary cue: youth / feminine / manual)
/// - `2`: Personalized Visual Introduction + Theme Studio Recommendations (all 20)
/// - `3`: Optional Non-Portrait Avatar Badge Selector
/// - `4`: Account / Guest Mode + Privacy First Highlights
/// - `5`: Adaptive Completion Summary → Home (or Cyber Guardian / pop on replay)
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
    this.updateController,
    this.biometricGateway,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.isReplay = false,
    this.initialStep,
    this.initialTemporaryCue,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final bool isReplay;
  final int? initialStep;
  /// Optional initial RAM-only cue (used by tests / screenshot capture only).
  final OnboardingVisualCue? initialTemporaryCue;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 6;
  late int _step;
  /// STRICTLY RAM-ONLY temporary recommendation input — cleared on finish.
  OnboardingVisualCue? _temporaryCue;

  @override
  void initState() {
    super.initState();
    _temporaryCue = widget.initialTemporaryCue;
    _step = (widget.initialStep ??
            (widget.isReplay ? 1 : widget.controller.onboardingResumeStep))
        .clamp(0, _totalSteps - 1);
  }

  void _goToStep(int nextStep) {
    final clamped = nextStep.clamp(0, _totalSteps - 1);
    if (clamped == _step) return;
    setState(() => _step = clamped);
    if (!widget.isReplay) {
      // Persists step index ONLY — NEVER persists `_temporaryCue`.
      widget.controller.saveOnboardingStep(clamped);
    }
  }

  void _next() {
    if (_step < _totalSteps - 1) {
      _goToStep(_step + 1);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_step > 0) {
      _goToStep(_step - 1);
    }
  }

  Future<void> _finish() async {
    // Drop temporary cue from RAM immediately on finish.
    _temporaryCue = null;
    await widget.controller.completeOnboarding();
    if (!mounted) return;
    if (widget.isReplay && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    final next = widget.controller.biometricLockEnabled
        ? CyberGuardianScreen(
            controller: widget.controller,
            updateController: widget.updateController,
            gateway: widget.biometricGateway,
            basirahController: widget.basirahController,
            basirahIntelligenceController: widget.basirahIntelligenceController,
            gamificationController: widget.gamificationController,
            protectionController: widget.protectionController,
            threatRadarController: widget.threatRadarController,
          )
        : AppShell(
            controller: widget.controller,
            updateController: widget.updateController,
            biometricGateway: widget.biometricGateway,
            basirahController: widget.basirahController,
            basirahIntelligenceController: widget.basirahIntelligenceController,
            gamificationController: widget.gamificationController,
            protectionController: widget.protectionController,
            threatRadarController: widget.threatRadarController,
          );
    Navigator.of(context).pushReplacement(
      FadeSlideRoute<void>(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final isLast = _step == _totalSteps - 1;
        final effectiveCue = _temporaryCue ?? OnboardingVisualCue.manual;

        final ctaLabel = switch (_step) {
          0 => s.obGetStarted,
          5 => s.obLaunchNow,
          _ => s.next,
        };
        final ctaIcon = switch (_step) {
          0 => widget.controller.isAr
              ? Icons.arrow_back_rounded
              : Icons.arrow_forward_rounded,
          5 => Icons.auto_awesome_rounded,
          _ => widget.controller.isAr
              ? Icons.arrow_back_rounded
              : Icons.arrow_forward_rounded,
        };

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [t.screenBackdropStart, p.surface],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top Bar (Back / Brand Logo / Language / Skip)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        if (_step > 0)
                          IconButton(
                            key: const ValueKey('ob-back-btn'),
                            tooltip: s.obBack,
                            onPressed: _back,
                            icon: Icon(
                              widget.controller.isAr
                                  ? Icons.arrow_forward_rounded
                                  : Icons.arrow_back_rounded,
                              color: p.text,
                            ),
                          )
                        else
                          const SizedBox(width: 6),
                        const Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: NexaryxLogo(size: 24),
                            ),
                          ),
                        ),
                        TextButton(
                          key: const ValueKey('ob-lang-btn'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(40, 40),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: widget.controller.toggleLanguage,
                          child: Text(
                            widget.controller.isAr ? 'EN' : 'عربي',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: widget.controller.isAr
                                  ? NexaryxTheme.englishFont
                                  : NexaryxTheme.defaultLabelFont,
                              fontFamilyFallback: NexaryxTheme.fontFallback,
                              color: p.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!isLast)
                          TextButton(
                            key: const ValueKey('ob-skip-btn'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(40, 40),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: _finish,
                            child: Text(
                              s.skip,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: NexaryxTheme.labelFontOf(context),
                                fontFamilyFallback: NexaryxTheme.fontFallback,
                                color: p.sub,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Thin animated step progress bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Semantics(
                      label: s.obStepOf(_step + 1, _totalSteps),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Stack(
                          children: [
                            Container(height: 5, color: p.track),
                            AnimatedFractionallySizedBox(
                              duration: disableMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              widthFactor: (_step + 1) / _totalSteps,
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: p.heroGradient),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Active Step Body
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: disableMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: KeyedSubtree(
                        key: ValueKey('ob-step-$_step'),
                        child: switch (_step) {
                          0 => _WelcomeLanguageStep(controller: widget.controller),
                          1 => OnboardingPersonalizationStep(
                              strings: s,
                              selectedCue: _temporaryCue,
                              activeThemeId: widget.controller.themeId,
                              onSelectCue: (cue) => setState(() => _temporaryCue = cue),
                            ),
                          2 => OnboardingThemeStep(
                              controller: widget.controller,
                              temporaryCue: effectiveCue,
                            ),
                          3 => OnboardingAvatarStep(
                              strings: s,
                              isAr: widget.controller.isAr,
                              selectedAvatarId: widget.controller.avatarPresetId,
                              onSelectAvatar: widget.controller.setAvatarPresetId,
                            ),
                          4 => OnboardingAccountStep(
                              strings: s,
                              onContinueAsGuest: () => _goToStep(5),
                            ),
                          _ => _CompletionStep(
                              controller: widget.controller,
                              temporaryCue: _temporaryCue,
                            ),
                        },
                      ),
                    ),
                  ),

                  // Bottom CTA bar (hidden on Step 4 where Guest/Auth actions lead)
                  if (_step != 4)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                      child: NexaryxGradientButton(
                        key: ValueKey(_step == 5 ? 'ob-launch-btn' : 'ob-next-btn'),
                        expanded: true,
                        label: ctaLabel,
                        icon: ctaIcon,
                        onPressed: _next,
                      ),
                    )
                  else
                    const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeLanguageStep extends StatelessWidget {
  const _WelcomeLanguageStep({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final art = VisualPresentationResolver.resolve(
      themeId: controller.themeId,
      placement: ArtworkPlacement.onboardingWelcome,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.stroke),
              boxShadow: [
                BoxShadow(
                  color: p.heroGradient[1].withValues(alpha: 0.22),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: PortraitFocalFrame(
              artwork: art,
              borderRadius: 23,
              bottomScrim: true,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            s.obWelcomeTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.displayFontOf(context),
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: p.text,
              height: 1.28,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.obWelcomeBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 14.5,
              color: p.sub,
              height: 1.62,
            ),
          ),
          const SizedBox(height: 20),

          // Segmented Language Picker (instant AR / EN, scales cleanly on 320px @ 1.4x)
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.panel,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LangSegment(
                      key: const ValueKey('ob-seg-ar'),
                      label: 'العربية',
                      fontFamily: NexaryxTheme.defaultLabelFont,
                      selected: controller.isAr,
                      onTap: () => controller.setLanguage(true),
                    ),
                    const SizedBox(width: 4),
                    _LangSegment(
                      key: const ValueKey('ob-seg-en'),
                      label: 'English',
                      fontFamily: NexaryxTheme.englishFont,
                      selected: !controller.isAr,
                      onTap: () => controller.setLanguage(false),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LangSegment extends StatelessWidget {
  const _LangSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.fontFamily,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: selected ? p.gold : Colors.transparent,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: fontFamily ?? NexaryxTheme.labelFontOf(context),
                fontFamilyFallback: NexaryxTheme.fontFallback,
                color: selected ? t.onPrimary : p.sub,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionStep extends StatelessWidget {
  const _CompletionStep({
    required this.controller,
    required this.temporaryCue,
  });

  final AppController controller;
  final OnboardingVisualCue? temporaryCue;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final isAr = controller.isAr;
    final activeDef = CyberelleThemeRegistry.byId(controller.themeId);
    final preset = AvatarCatalog.byId(controller.avatarPresetId);
    final signedIn =
        AccountScopeProvider.maybeOf(context)?.authController.currentUser != null;

    final art = VisualPresentationResolver.resolve(
      themeId: controller.themeId,
      placement: ArtworkPlacement.onboardingCompletion,
      temporaryCue: temporaryCue,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 245),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.stroke),
                boxShadow: [
                  BoxShadow(
                    color: p.heroGradient[1].withValues(alpha: 0.24),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: PortraitFocalFrame(
                artwork: art,
                borderRadius: 23,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.obCompletionTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.displayFontOf(context),
              fontSize: 23.5,
              fontWeight: FontWeight.w800,
              color: p.text,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.obCompletionBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 14.2,
              color: p.sub,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 18),

          // Non-sensitive preference summary chips (NEVER includes gender/cue!)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _SummaryChip(
                icon: Icons.translate_rounded,
                label: '${s.obSummaryLanguage}: ${isAr ? 'العربية' : 'English'}',
              ),
              _SummaryChip(
                icon: Icons.palette_outlined,
                label: '${s.obSummaryTheme}: ${activeDef.name(isAr)}',
              ),
              _SummaryChip(
                icon: preset?.icon ?? Icons.shield_outlined,
                label:
                    '${s.obSummaryAvatar}: ${preset?.label(isAr) ?? s.obSummaryDefaultLogo}',
              ),
              _SummaryChip(
                icon: signedIn ? Icons.verified_user_rounded : Icons.explore_outlined,
                label:
                    '${s.obSummaryMode}: ${signedIn ? s.obSummaryAccount : s.obSummaryGuest}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: p.panel,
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
                fontSize: 11.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
