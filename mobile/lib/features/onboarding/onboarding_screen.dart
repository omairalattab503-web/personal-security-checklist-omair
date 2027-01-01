import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_intelligence_controller.dart';
import '../biometric/biometric_auth_controller.dart';
import '../gamification/gamification_controller.dart';
import '../protection/protection_controller.dart';
import '../shell/app_shell.dart';
import '../threat_intel/threat_radar_controller.dart';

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

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  static const _slideIcons = [
    Icons.fingerprint_rounded,
    Icons.radar_rounded,
    Icons.auto_stories_rounded,
    Icons.verified_user_rounded,
  ];

  static const _slideGradients = [
    [Color(0xFFFEDA75), Color(0xFFFA7E1E), Color(0xFFD62976)],
    [Color(0xFFD62976), Color(0xFF962FBF), Color(0xFF4F5BD5)],
    [Color(0xFF962FBF), Color(0xFF4F5BD5), Color(0xFF38BDF8)],
    [Color(0xFFFA7E1E), Color(0xFFD62976), Color(0xFF962FBF)],
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await widget.controller.completeOnboarding();
    if (!mounted) return;
    if (widget.isReplay && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      FadeSlideRoute<void>(
        builder: (_) => AppShell(
          controller: widget.controller,
          updateController: widget.updateController,
          biometricGateway: widget.biometricGateway,
          basirahController: widget.basirahController,
          basirahIntelligenceController: widget.basirahIntelligenceController,
          gamificationController: widget.gamificationController,
          protectionController: widget.protectionController,
          threatRadarController: widget.threatRadarController,
        ),
      ),
    );
  }

  void _next() {
    if (_page < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        final slides = s.onboardingSlides;
        final isLast = _page == slides.length - 1;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.brightness == Brightness.dark
                    ? [const Color(0xFF140924), p.surface]
                    : [const Color(0xFFFFF4FA), p.surface],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: NexaryxLogo(size: 26),
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(40, 40),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: widget.controller.toggleLanguage,
                          child: Text(
                            widget.controller.isAr ? 'EN' : 'عربي',
                            maxLines: 1,
                            style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (!isLast)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(40, 40),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: _finish,
                            child: Text(
                              s.skip,
                              maxLines: 1,
                              style: TextStyle(color: p.sub, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Slides
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: slides.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (context, index) {
                        final (title, subtitle) = slides[index];
                        final grad = _slideGradients[index % _slideGradients.length];
                        return LayoutBuilder(
                          builder: (context, constraints) => SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (constraints.maxHeight - 24).clamp(0, double.infinity),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // CYBERELLE visual centerpiece across all 4 onboarding slides
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxHeight: 260),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        color: (index == 2)
                                            ? p.lavender.withValues(
                                                alpha: p.brightness == Brightness.dark
                                                    ? 0.42
                                                    : 0.72,
                                              )
                                            : null,
                                        border: Border.all(
                                          color: p.stroke.withValues(alpha: 0.9),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: grad[1].withValues(alpha: 0.24),
                                            blurRadius: 20,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(23),
                                        child: AspectRatio(
                                          aspectRatio: 3 / 4,
                                          child: Builder(
                                            builder: (context) {
                                              final image = Image.asset(
                                                switch (index) {
                                                  0 => CyberelleAssets.onboardingPrivacy,
                                                  1 => CyberelleAssets.onboardingScamAwareness,
                                                  2 => CyberelleAssets.achievementLearningMilestone,
                                                  _ => CyberelleAssets.onboardingEmpowerment,
                                                },
                                                fit: index == 2
                                                    ? BoxFit.contain
                                                    : BoxFit.cover,
                                                alignment: Alignment.center,
                                                cacheWidth: index == 2 ? 384 : 600,
                                                errorBuilder: (_, __, ___) => DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(colors: grad),
                                                  ),
                                                  child: Icon(
                                                    _slideIcons[index % _slideIcons.length],
                                                    size: 48,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              );
                                              if (index == 2) {
                                                return Padding(
                                                  padding: const EdgeInsets.all(20),
                                                  child: image,
                                                );
                                              }
                                              return image;
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 26),
                                  Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.displayFontOf(context),
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: p.text,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.bodyFontOf(context),
                                      fontSize: 15,
                                      color: p.sub,
                                      height: 1.65,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Bottom controls & animated gradient indicator dots
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < slides.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: i == _page ? 28 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: i == _page
                                      ? LinearGradient(colors: p.heroGradient)
                                      : null,
                                  color: i == _page ? null : p.track,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        NexaryxGradientButton(
                          expanded: true,
                          label: isLast ? s.startJourney : s.next,
                          icon: isLast
                              ? Icons.auto_awesome_rounded
                              : (widget.controller.isAr
                                  ? Icons.arrow_back_rounded
                                  : Icons.arrow_forward_rounded),
                          onPressed: _next,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
