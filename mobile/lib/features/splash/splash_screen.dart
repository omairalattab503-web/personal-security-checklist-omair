import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../basirah/basirah_controller.dart';
import '../biometric/biometric_auth_controller.dart';
import '../biometric/cyber_guardian_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../shell/app_shell.dart';

/// Lightweight, luminous branded splash screen transitioning smoothly into Onboarding, Cyber Guardian, or Home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.controller,
    this.updateController,
    this.biometricGateway,
    this.basirahController,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final BasirahController? basirahController;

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

  void _navigateNext() {
    if (!mounted) return;
    final Widget next;
    if (!widget.controller.onboardingCompleted) {
      next = OnboardingScreen(
        controller: widget.controller,
        updateController: widget.updateController,
        basirahController: widget.basirahController,
      );
    } else if (widget.controller.biometricLockEnabled) {
      next = CyberGuardianScreen(
        controller: widget.controller,
        updateController: widget.updateController,
        gateway: widget.biometricGateway,
        basirahController: widget.basirahController,
      );
    } else {
      next = AppShell(
        controller: widget.controller,
        updateController: widget.updateController,
        biometricGateway: widget.biometricGateway,
        basirahController: widget.basirahController,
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
      body: AuroraBackdrop(
        borderRadius: 0,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.brightness == Brightness.dark
                  ? [const Color(0xFF140924), const Color(0xFF1F1038)]
                  : [const Color(0xFFFFF9FC), const Color(0xFFF3E8FF)],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: Tween<double>(begin: 0.72, end: 1.0).animate(curved),
                  child: FadeTransition(
                    opacity: _anim,
                    child: const NexaryxLogo(
                      size: 118,
                      variant: NexaryxLogoVariant.splash,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FadeTransition(
                  opacity: _anim,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        colors: p.brandGradient,
                      ).createShader(bounds),
                      child: const Text(
                        'NEXARYX',
                        style: TextStyle(
                          fontFamily: NexaryxTheme.englishFont,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FadeTransition(
                  opacity: _anim,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      s.splashTagline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: NexaryxTheme.labelFontOf(context),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.sub,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
