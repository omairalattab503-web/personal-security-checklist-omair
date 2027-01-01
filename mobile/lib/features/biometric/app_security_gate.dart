import 'package:flutter/material.dart';

import '../../core/security/screen_security_service.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_intelligence_controller.dart';
import '../gamification/gamification_controller.dart';
import '../protection/protection_controller.dart';
import '../threat_intel/threat_radar_controller.dart';
import 'biometric_auth_controller.dart';
import 'cyber_guardian_screen.dart';

/// Marker `InheritedWidget` exposing the active global [AppSecurityGate] so
/// descendant widgets (e.g. `AppShell`) avoid duplicating relock logic.
class AppSecurityGateScope extends InheritedWidget {
  const AppSecurityGateScope({
    super.key,
    required this.active,
    this.isLocked = false,
    required super.child,
  });

  final bool active;
  final bool isLocked;

  static AppSecurityGateScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppSecurityGateScope>();
  }

  @override
  bool updateShouldNotify(covariant AppSecurityGateScope oldWidget) =>
      oldWidget.active != active || oldWidget.isLocked != isLocked;
}

/// Top-level authentication & privacy veil placed inside `MaterialApp.builder`,
/// above the ENTIRE `Navigator` hierarchy — protecting pushed routes, dialogs,
/// modal bottom sheets, Cyber SOS, trusted contacts, and BASIRAH screens.
///
/// Lifecycle guarantees:
/// - On `inactive`/`hidden`/`paused` (when biometric lock is enabled and no OS
///   biometric prompt is active), immediately obscures the app behind an opaque
///   privacy veil so recent-app previews cannot capture sensitive content.
/// - On `resumed`, enforces relock via `CyberGuardianScreen` whenever background
///   duration meets or exceeds [relockGraceDuration].
/// - Underlying content is wrapped with `Visibility(visible: false, ...)` +
///   `AbsorbPointer` + `ExcludeSemantics` while veiled or locked so it cannot
///   be seen, tapped, or read by screen readers.
/// - Coordinates Android `FLAG_SECURE` via [ScreenSecurityController].
class AppSecurityGate extends StatefulWidget {
  const AppSecurityGate({
    super.key,
    required this.controller,
    required this.child,
    this.screenSecurityController,
    this.biometricGateway,
    this.updateController,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.relockGraceDuration = const Duration(seconds: 30),
    this.autoPromptOnLock = true,
  });

  final AppController controller;
  final Widget child;
  final ScreenSecurityController? screenSecurityController;
  final BiometricGateway? biometricGateway;
  final UpdateController? updateController;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final Duration relockGraceDuration;
  final bool autoPromptOnLock;

  @override
  State<AppSecurityGate> createState() => _AppSecurityGateState();
}

class _AppSecurityGateState extends State<AppSecurityGate>
    with WidgetsBindingObserver {
  static const _lockToken = 'cyber_guardian_global_lock';
  late final ScreenSecurityController _ownedScreenSecurity =
      ScreenSecurityController();

  ScreenSecurityController get _screenSecurity =>
      widget.screenSecurityController ?? _ownedScreenSecurity;

  DateTime? _pausedAt;
  bool _locked = false;
  bool _privacyVeil = false;
  bool _promptInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_syncScreenSecurity);
    _syncScreenSecurity();
  }

  @override
  void didUpdateWidget(covariant AppSecurityGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncScreenSecurity);
      widget.controller.addListener(_syncScreenSecurity);
    }
    _syncScreenSecurity();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncScreenSecurity);
    WidgetsBinding.instance.removeObserver(this);
    _screenSecurity.release(_lockToken);
    _ownedScreenSecurity.dispose();
    super.dispose();
  }

  void _syncScreenSecurity() {
    if (widget.controller.biometricLockEnabled || _locked) {
      _screenSecurity.acquire(_lockToken);
    } else {
      _screenSecurity.release(_lockToken);
    }
    if (!widget.controller.biometricLockEnabled && (_locked || _privacyVeil)) {
      if (mounted) {
        setState(() {
          _locked = false;
          _privacyVeil = false;
          _pausedAt = null;
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.controller.biometricLockEnabled) {
      return;
    }

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        // OS biometric sheets trigger `inactive`; never hide the prompt or
        // restart the grace timer while authentication is actively running.
        if (_promptInProgress) return;
        if (!_privacyVeil && mounted) {
          setState(() => _privacyVeil = true);
        }
        break;
      case AppLifecycleState.paused:
        if (_promptInProgress) return;
        _pausedAt ??= DateTime.now();
        if (!_privacyVeil && mounted) {
          setState(() => _privacyVeil = true);
        }
        break;
      case AppLifecycleState.resumed:
        if (_promptInProgress) return;
        final paused = _pausedAt;
        _pausedAt = null;
        final shouldLock = !_locked &&
            paused != null &&
            DateTime.now().difference(paused) >= widget.relockGraceDuration;
        if (mounted && (shouldLock || _privacyVeil)) {
          setState(() {
            if (shouldLock) _locked = true;
            _privacyVeil = false;
          });
          _syncScreenSecurity();
        }
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  void _handlePromptStateChanged(bool active) {
    _promptInProgress = active;
  }

  void _handleUnlocked() {
    if (!mounted) return;
    setState(() {
      _locked = false;
      _privacyVeil = false;
      _pausedAt = null;
    });
    _syncScreenSecurity();
  }

  @override
  Widget build(BuildContext context) {
    final obscured = widget.controller.biometricLockEnabled &&
        (_locked || _privacyVeil);

    return ScreenSecurityProvider(
      controller: _screenSecurity,
      child: AppSecurityGateScope(
        active: true,
        isLocked: widget.controller.biometricLockEnabled && _locked,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              excluding: obscured,
              child: AbsorbPointer(
                absorbing: obscured,
                child: Visibility(
                  visible: !obscured,
                  maintainState: true,
                  maintainAnimation: true,
                  maintainSize: true,
                  child: widget.child,
                ),
              ),
            ),
            if (widget.controller.biometricLockEnabled && _locked)
              Positioned.fill(
                child: CyberGuardianScreen(
                  key: const ValueKey('global-cyber-guardian-gate'),
                  controller: widget.controller,
                  updateController: widget.updateController,
                  gateway: widget.biometricGateway,
                  basirahController: widget.basirahController,
                  basirahIntelligenceController:
                      widget.basirahIntelligenceController,
                  gamificationController: widget.gamificationController,
                  protectionController: widget.protectionController,
                  threatRadarController: widget.threatRadarController,
                  autoPrompt: widget.autoPromptOnLock,
                  onPromptStateChanged: _handlePromptStateChanged,
                  onUnlocked: _handleUnlocked,
                ),
              )
            else if (widget.controller.biometricLockEnabled && _privacyVeil)
              Positioned.fill(
                child: _PrivacyVeil(controller: widget.controller),
              ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyVeil extends StatelessWidget {
  const _PrivacyVeil({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    return Material(
      key: const ValueKey('global-privacy-veil'),
      color: p.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NexaryxLogo(
                size: 56,
                variant: NexaryxLogoVariant.standalone,
              ),
              const SizedBox(height: 16),
              Icon(Icons.shield_rounded, color: p.gold, size: 28),
              const SizedBox(height: 10),
              Text(
                s.cgPrivacyVeilLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: NexaryxTheme.labelFontOf(context),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: p.sub,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
