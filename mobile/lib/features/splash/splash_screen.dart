import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_intelligence_controller.dart';
import '../biometric/biometric_auth_controller.dart';
import '../biometric/cyber_guardian_screen.dart';
import '../gamification/gamification_controller.dart';
import '../onboarding/onboarding_screen.dart';
import '../protection/protection_controller.dart';
import '../shell/app_shell.dart';
import '../threat_intel/threat_radar_controller.dart';

/// Lightweight, luminous branded splash screen transitioning smoothly into Onboarding, Cyber Guardian, or Home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.controller,
    this.updateController,
    this.biometricGateway,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
  );
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _anim.forward();
    _navTimer = Timer(const Duration(milliseconds: 1150), _navigateNext);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && !_anim.isCompleted) {
      _anim.value = 1.0;
    }
  }

  void _navigateNext() {
    if (!mounted) return;
    final Widget next;
    if (!widget.controller.onboardingCompleted) {
      next = OnboardingScreen(
        controller: widget.controller,
        updateController: widget.updateController,
        biometricGateway: widget.biometricGateway,
        basirahController: widget.basirahController,
        basirahIntelligenceController: widget.basirahIntelligenceController,
        gamificationController: widget.gamificationController,
        protectionController: widget.protectionController,
        threatRadarController: widget.threatRadarController,
      );
    } else if (widget.controller.biometricLockEnabled) {
      next = CyberGuardianScreen(
        controller: widget.controller,
        updateController: widget.updateController,
        gateway: widget.biometricGateway,
        basirahController: widget.basirahController,
        basirahIntelligenceController: widget.basirahIntelligenceController,
        gamificationController: widget.gamificationController,
        protectionController: widget.protectionController,
        threatRadarController: widget.threatRadarController,
      );
    } else {
      next = AppShell(
        controller: widget.controller,
        updateController: widget.updateController,
        biometricGateway: widget.biometricGateway,
        basirahController: widget.basirahController,
        basirahIntelligenceController: widget.basirahIntelligenceController,
        gamificationController: widget.gamificationController,
        protectionController: widget.protectionController,
        threatRadarController: widget.threatRadarController,
      );
    }
    Navigator.of(context).pushReplacement(FadeSlideRoute<void>(builder: (_) => next));
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = widget.controller.strings;
    final curved = CurvedAnimation(parent: _anim, curve: Curves.easeOutBack);

    return Scaffold(
      backgroundColor: const Color(0xFF07070D),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Cinematic CYBERELLE character hero photograph (portrait artwork on phones, wide hero on tablets/landscape)
          FadeTransition(
            opacity: _anim,
            child: Builder(
              builder: (context) {
                final size = MediaQuery.sizeOf(context);
                final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
                final isPortrait = size.aspectRatio < 0.85;
                final maxDecode = isPortrait ? 900 : 1600;
                final decodeW = (size.width * dpr).round().clamp(480, maxDecode);
                return Image.asset(
                  isPortrait
                      ? CyberelleAssets.splashMobile
                      : 'assets/images/cyberelle/cyberelle_hero_wide.webp',
                  fit: BoxFit.cover,
                  alignment: isPortrait
                      ? const Alignment(0.0, -0.55)
                      : const Alignment(0.55, -0.25),
                  cacheWidth: decodeW,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: Color(0xFF07070D)),
                );
              },
            ),
          ),

          // Deep cinematic vignette keeping her face & glasses completely unobstructed
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.38, 0.72, 1.0],
                colors: [
                  Color(0x3307070D),
                  Color(0x1807070D),
                  Color(0xC807070D),
                  Color(0xF507070D),
                ],
              ),
            ),
          ),

          // Brand lockup & taglines positioned cleanly in the lower safe area
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 34),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.78, end: 1.0).animate(curved),
                      child: FadeTransition(
                        opacity: _anim,
                        child: const NexaryxLogo(
                          size: 54,
                          variant: NexaryxLogoVariant.standalone,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FadeTransition(
                      opacity: _anim,
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              colors: p.brandGradient,
                            ).createShader(bounds),
                            child: Text(
                              s.brandName,
                              maxLines: 1,
                              style: const TextStyle(
                                fontFamily: NexaryxTheme.englishFont,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 5.0,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FadeTransition(
                      opacity: _anim,
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          s.brandEnglishTagline,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: NexaryxTheme.englishFont,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.9,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                    ),
                    if (widget.controller.isAr) ...[
                      const SizedBox(height: 8),
                      FadeTransition(
                        opacity: _anim,
                        child: Text(
                          s.brandArabicTagline,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: NexaryxTheme.labelFontOf(context),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.82),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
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
