import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_intelligence_controller.dart';
import '../gamification/gamification_controller.dart';
import '../protection/protection_controller.dart';
import '../shell/app_shell.dart';
import '../threat_intel/threat_radar_controller.dart';
import 'animated_fingerprint_widget.dart';
import 'auth_feedback_widgets.dart';
import 'biometric_auth_controller.dart';
import 'cyber_shield_widget.dart';

/// Premium biometric-only entry experience (`CYBER GUARDIAN`).
///
/// Strictly delegates identity verification to native Android/iOS biometric APIs
/// via `BiometricAuthenticationController` (`local_auth`). Never offers PIN/password
/// fallback and never simulates authentication success.
class CyberGuardianScreen extends StatefulWidget {
  const CyberGuardianScreen({
    super.key,
    required this.controller,
    this.updateController,
    this.gateway,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.onUnlocked,
    this.onPromptStateChanged,
    this.autoPrompt = true,
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? gateway;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final VoidCallback? onUnlocked;
  final ValueChanged<bool>? onPromptStateChanged;
  final bool autoPrompt;

  @override
  State<CyberGuardianScreen> createState() => _CyberGuardianScreenState();
}

class _CyberGuardianScreenState extends State<CyberGuardianScreen> {
  late final BiometricAuthenticationController _authController =
      BiometricAuthenticationController(gateway: widget.gateway);
  Timer? _successTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autoPrompt) {
        _triggerAuth();
      } else {
        _authController.checkAvailability();
      }
    });
  }

  @override
  void dispose() {
    _successTimer?.cancel();
    _authController.dispose();
    super.dispose();
  }

  Future<void> _triggerAuth() async {
    widget.onPromptStateChanged?.call(true);
    final bool ok;
    try {
      ok = await _authController.authenticate(
        reason: widget.controller.strings.cgAuthReason,
      );
    } finally {
      widget.onPromptStateChanged?.call(false);
    }
    if (!ok || !mounted) return;

    final delay = AmbientMotionScope.isEnabled(context)
        ? const Duration(milliseconds: 850)
        : Duration.zero;
    if (delay == Duration.zero) {
      _proceedUnlocked();
    } else {
      _successTimer = Timer(delay, _proceedUnlocked);
    }
  }

  void _proceedUnlocked() {
    if (!mounted) return;
    if (widget.onUnlocked != null) {
      widget.onUnlocked!();
      return;
    }
    Navigator.of(context).pushReplacement(
      FadeSlideRoute<void>(
        builder: (_) => AppShell(
          controller: widget.controller,
          updateController: widget.updateController,
          biometricGateway: widget.gateway,
          basirahController: widget.basirahController,
          basirahIntelligenceController: widget.basirahIntelligenceController,
          gamificationController: widget.gamificationController,
          protectionController: widget.protectionController,
          threatRadarController: widget.threatRadarController,
        ),
      ),
    );
  }

  Future<void> _disableAndContinue() async {
    await widget.controller.setBiometricLockEnabled(false);
    if (!mounted) return;
    _proceedUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    final s = widget.controller.strings;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: AuroraBackdrop(
          borderRadius: 0,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [const Color(0xFF120822), const Color(0xFF201038)]
                    : [const Color(0xFFFFF9FC), const Color(0xFFF3E8FF)],
              ),
            ),
            child: SafeArea(
              child: ListenableBuilder(
                listenable: _authController,
                builder: (context, _) {
                  final state = _authController.state;
                  final isSuccess = state == BiometricAuthState.success;
                  final isError = state == BiometricAuthState.failed ||
                      state == BiometricAuthState.lockedOut ||
                      state == BiometricAuthState.permanentlyLockedOut ||
                      state == BiometricAuthState.unavailable ||
                      state == BiometricAuthState.notEnrolled;

                  final instruction = _authController.isScanning
                      ? s.cgScanningLabel
                      : (_authController.kind == BiometricKind.face
                          ? s.cgInstructionFace
                          : s.cgInstructionFingerprint);

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 40).clamp(0, double.infinity),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Brand pill
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: p.panel.withValues(alpha: isDark ? 0.68 : 0.9),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: p.stroke),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.shield_rounded, size: 15, color: p.gold),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        s.cgBadge,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: NexaryxTheme.englishFont,
                                          color: p.gold,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Center shield & welcome copy
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 20),
                                child: Column(
                                  children: [
                                    CyberShieldWidget(
                                      state: state,
                                      size: constraints.maxWidth < 340 ? 168 : 196,
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      s.cgWelcomeWithName(widget.controller.displayName),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: NexaryxTheme.displayFontOf(context),
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: p.text,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      s.cgWelcomeSubtitle,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: NexaryxTheme.bodyFontOf(context),
                                        fontSize: 14.5,
                                        color: p.sub,
                                        height: 1.55,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Interactive biometric area
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                child: isSuccess
                                    ? AuthenticationSuccessAnimation(
                                        key: const ValueKey('success'),
                                        strings: s,
                                      )
                                    : isError
                                        ? AuthenticationErrorState(
                                            key: ValueKey('err-$state'),
                                            state: state,
                                            strings: s,
                                            onRetry: state == BiometricAuthState.permanentlyLockedOut
                                                ? null
                                                : _triggerAuth,
                                            onDisableAndContinue: _disableAndContinue,
                                          )
                                        : Column(
                                            key: const ValueKey('prompt'),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AnimatedFingerprintWidget(
                                                state: state,
                                                kind: _authController.kind,
                                                label: instruction,
                                                onTap: _triggerAuth,
                                              ),
                                              const SizedBox(height: 14),
                                              Text(
                                                instruction,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontFamily: NexaryxTheme.labelFontOf(context),
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: p.text,
                                                ),
                                              ),
                                            ],
                                          ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
