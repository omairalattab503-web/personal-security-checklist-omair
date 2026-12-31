import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/design_system.dart';
import 'biometric_auth_controller.dart';

/// Celebratory success feedback shown only after real native biometric verification succeeds.
class AuthenticationSuccessAnimation extends StatelessWidget {
  const AuthenticationSuccessAnimation({
    super.key,
    required this.strings,
  });

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1.0),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.essential.withValues(alpha: 0.16),
              border: Border.all(color: p.essential, width: 2),
            ),
            child: Icon(Icons.check_rounded, color: p.essential, size: 38),
          ),
          const SizedBox(height: 16),
          Text(
            strings.cgSuccessTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.displayFontOf(context),
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: p.essential,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            strings.cgSuccessSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.sub,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Friendly error & recovery state respecting OS biometric lockout and hardware limitations.
class AuthenticationErrorState extends StatelessWidget {
  const AuthenticationErrorState({
    super.key,
    required this.state,
    required this.strings,
    required this.onRetry,
    this.onDisableAndContinue,
  });

  final BiometricAuthState state;
  final AppStrings strings;
  final VoidCallback? onRetry;
  final VoidCallback? onDisableAndContinue;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final (title, body, color, icon, canDisable) = switch (state) {
      BiometricAuthState.lockedOut => (
          strings.cgLockedOutTitle,
          strings.cgLockedOutBody,
          p.optional,
          Icons.hourglass_top_rounded,
          false,
        ),
      BiometricAuthState.permanentlyLockedOut => (
          strings.cgPermLockedTitle,
          strings.cgPermLockedBody,
          p.advanced,
          Icons.lock_clock_rounded,
          false,
        ),
      BiometricAuthState.unavailable => (
          strings.cgUnavailableTitle,
          strings.cgUnavailableBody,
          p.optional,
          Icons.phonelink_erase_rounded,
          true,
        ),
      BiometricAuthState.notEnrolled => (
          strings.cgNotEnrolledTitle,
          strings.cgNotEnrolledBody,
          p.info,
          Icons.fingerprint_rounded,
          true,
        ),
      _ => (
          strings.cgFailedTitle,
          strings.cgFailedBody,
          p.advanced,
          Icons.error_outline_rounded,
          false,
        ),
    };

    return NexaryxCard(
      padding: const EdgeInsets.all(16),
      borderColor: color.withValues(alpha: 0.45),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.displayFontOf(context),
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.sub, fontSize: 12.8, height: 1.55),
          ),
          const SizedBox(height: 14),
          if (canDisable && onDisableAndContinue != null)
            NexaryxSecondaryButton(
              expanded: true,
              label: strings.cgDisableAndContinue,
              onPressed: onDisableAndContinue,
            )
          else if (onRetry != null)
            NexaryxGradientButton(
              expanded: true,
              label: strings.cgRetryBtn,
              icon: Icons.fingerprint_rounded,
              onPressed: onRetry,
            ),
        ],
      ),
    );
  }
}
