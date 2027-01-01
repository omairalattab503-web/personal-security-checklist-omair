import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_logo.dart';
import 'age_eligibility_guard.dart';
import 'auth_controller.dart';
import 'auth_models.dart';

/// Premium, bilingual, theme-aware Authentication screen for CYBERELLE.
///
/// Honors every Phase 02 privacy guarantee:
/// - **Guest Mode** is always one tap away with zero registration pressure.
/// - **Neutral 18+ age check** runs purely in RAM before creating an account
///   (never stores birth year or birth date).
/// - **Non-enumerating errors** and zero gender/PII fields.
/// - Works across all 20 themes via [NexaryxPalette] & [CyberelleSurfaceTokens].
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authController,
    required this.strings,
    required this.isAr,
    this.initialSignUp = false,
    this.onAuthenticated,
  });

  final AuthController authController;
  final AppStrings strings;
  final bool isAr;
  final bool initialSignUp;

  /// Invoked with `(user, ageGateConfirmed)` after a successful sign-in/sign-up.
  final Future<void> Function(AuthUser user, bool ageGateConfirmed)? onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

enum _AuthMode { signIn, signUp, reset, ageGate, ageBlocked }

class _AuthScreenState extends State<AuthScreen> {
  late _AuthMode _mode;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _birthYearCtrl = TextEditingController();
  bool _birthdayPassed = false;
  bool _obscurePass = true;
  bool _ageVerifiedInRam = false;
  bool _pendingGoogleAfterAge = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialSignUp ? _AuthMode.ageGate : _AuthMode.signIn;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _nameCtrl.dispose();
    _birthYearCtrl.dispose();
    super.dispose();
  }

  AppStrings get s => widget.strings;

  void _switchMode(_AuthMode next) {
    widget.authController.clearError();
    setState(() {
      _localError = null;
      _mode = next;
    });
  }

  Future<void> _submitAgeCheck() async {
    final year = AgeEligibilityGuard.parseBirthYear(_birthYearCtrl.text);
    final eligible = AgeEligibilityGuard.isEligibleByBirthYear(
      birthYear: year,
      birthdayPassedThisYear: _birthdayPassed,
    );
    // Clear the entered birth year immediately from memory buffer.
    _birthYearCtrl.clear();
    _birthdayPassed = false;

    if (!eligible) {
      setState(() {
        _ageVerifiedInRam = false;
        _pendingGoogleAfterAge = false;
        _mode = _AuthMode.ageBlocked;
      });
      return;
    }

    setState(() {
      _ageVerifiedInRam = true;
      _localError = null;
    });

    if (_pendingGoogleAfterAge) {
      _pendingGoogleAfterAge = false;
      await _submitGoogle();
    } else {
      setState(() => _mode = _AuthMode.signUp);
    }
  }

  Future<void> _submitSignIn() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _localError = s.authErrorMessage('invalidCredentials'));
      return;
    }
    setState(() => _localError = null);
    final res = await widget.authController.signInWithEmail(
      email: email,
      password: pass,
    );
    if (!mounted) return;
    if (res.ok && res.user != null) {
      _passCtrl.clear();
      if (widget.onAuthenticated != null) {
        await widget.onAuthenticated!(res.user!, false);
      } else {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _submitSignUp() async {
    if (!_ageVerifiedInRam) {
      _switchMode(_AuthMode.ageGate);
      return;
    }
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final confirm = _confirmCtrl.text;
    if (pass != confirm) {
      setState(() => _localError = s.authPasswordMismatch);
      return;
    }
    setState(() => _localError = null);
    final res = await widget.authController.signUpWithEmail(
      email: email,
      password: pass,
      displayName: _nameCtrl.text.trim(),
    );
    if (!mounted) return;
    if (res.ok && res.user != null) {
      _passCtrl.clear();
      _confirmCtrl.clear();
      if (widget.onAuthenticated != null) {
        await widget.onAuthenticated!(res.user!, true);
      } else {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _submitGoogle() async {
    if (_mode == _AuthMode.signUp && !_ageVerifiedInRam) {
      _pendingGoogleAfterAge = true;
      _switchMode(_AuthMode.ageGate);
      return;
    }
    setState(() => _localError = null);
    final res = await widget.authController.signInWithGoogle();
    if (!mounted) return;
    if (res.ok && res.user != null) {
      if (widget.onAuthenticated != null) {
        await widget.onAuthenticated!(res.user!, _ageVerifiedInRam);
      } else {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _submitReset() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _localError = s.authErrorMessage('invalidEmail'));
      return;
    }
    setState(() => _localError = null);
    await widget.authController.sendPasswordResetEmail(email);
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);

    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final ac = widget.authController;
        final errorMsg = _localError ??
            (ac.lastError != AuthErrorCode.none
                ? s.authErrorMessage(ac.lastError.name)
                : null);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.accountSectionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [t.screenBackdropStart, t.screenBackdropEnd],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                children: [
                  // Fixed CYBERELLE brand crest
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.panel,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.line),
                      ),
                      child: const NexaryxLogo(size: 26),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (!ac.isConfigured)
                    _InfoBanner(
                      icon: Icons.cloud_off_rounded,
                      color: p.optional,
                      text: s.authUnconfiguredNotice,
                    ),

                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    _InfoBanner(
                      key: const ValueKey('auth-error-banner'),
                      icon: Icons.error_outline_rounded,
                      color: p.advanced,
                      text: errorMsg,
                    ),
                  ],

                  if (ac.passwordResetSent && _mode == _AuthMode.reset) ...[
                    const SizedBox(height: 10),
                    _InfoBanner(
                      key: const ValueKey('auth-reset-sent-banner'),
                      icon: Icons.mark_email_read_outlined,
                      color: p.essential,
                      text: s.authResetSentMsg,
                    ),
                  ],

                  const SizedBox(height: 14),

                  if (_mode == _AuthMode.signIn || _mode == _AuthMode.signUp)
                    _SegmentedModeBar(
                      signInLabel: s.authTabSignIn,
                      signUpLabel: s.authTabSignUp,
                      isSignUp: _mode == _AuthMode.signUp,
                      onSignIn: () => _switchMode(_AuthMode.signIn),
                      onSignUp: () => _switchMode(
                        _ageVerifiedInRam ? _AuthMode.signUp : _AuthMode.ageGate,
                      ),
                    ),

                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: p.panel,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.line),
                    ),
                    child: switch (_mode) {
                      _AuthMode.ageGate => _buildAgeGate(p, ac),
                      _AuthMode.ageBlocked => _buildAgeBlocked(p),
                      _AuthMode.reset => _buildResetForm(p, ac),
                      _AuthMode.signIn => _buildSignInForm(p, ac),
                      _AuthMode.signUp => _buildSignUpForm(p, ac),
                    },
                  ),

                  const SizedBox(height: 16),

                  // Prominent Guest Mode button
                  OutlinedButton.icon(
                    key: const ValueKey('auth-continue-guest-btn'),
                    onPressed: ac.isBusy ? null : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.explore_outlined, size: 18),
                    label: Text(
                      s.authContinueGuest,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined, size: 15, color: p.sub),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.authPrivacyFootnote,
                          style: TextStyle(color: p.sub, fontSize: 11.5, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAgeGate(NexaryxPalette p, AuthController ac) {
    return Column(
      key: const ValueKey('auth-age-gate-card'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.authAgeGateTitle,
          style: TextStyle(
            fontFamily: NexaryxTheme.displayFontOf(context),
            color: p.text,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.authAgeGateBody,
          style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('auth-birth-year-field'),
          controller: _birthYearCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: InputDecoration(
            labelText: s.authBirthYearLabel,
            prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            key: const ValueKey('auth-birthday-passed-checkbox'),
            contentPadding: EdgeInsets.zero,
            value: _birthdayPassed,
            onChanged: (v) => setState(() => _birthdayPassed = v ?? false),
            title: Text(
              s.authBirthdayPassedLabel,
              style: TextStyle(color: p.text, fontSize: 12.5),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ),
        const SizedBox(height: 12),
        NexaryxGradientButton(
          key: const ValueKey('auth-age-continue-btn'),
          label: s.authAgeCheckContinue,
          icon: Icons.verified_user_outlined,
          expanded: true,
          onPressed: ac.isBusy ? null : _submitAgeCheck,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _switchMode(_AuthMode.signIn),
            child: Text(s.authTabSignIn),
          ),
        ),
      ],
    );
  }

  Widget _buildAgeBlocked(NexaryxPalette p) {
    return Column(
      key: const ValueKey('auth-age-blocked-card'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(Icons.shield_rounded, size: 44, color: p.essential),
        const SizedBox(height: 10),
        Text(
          s.authAgeIneligibleTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: NexaryxTheme.displayFontOf(context),
            color: p.text,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          s.authAgeIneligibleBody,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
        ),
      ],
    );
  }

  Widget _buildSignInForm(NexaryxPalette p, AuthController ac) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('auth-email-field'),
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: s.authEmailLabel,
            prefixIcon: const Icon(Icons.email_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('auth-password-field'),
          controller: _passCtrl,
          obscureText: _obscurePass,
          autofillHints: const [AutofillHints.password],
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: s.authPasswordLabel,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscurePass = !_obscurePass),
              icon: Icon(
                _obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () => _switchMode(_AuthMode.reset),
            child: Text(s.authForgotPassword, style: const TextStyle(fontSize: 12)),
          ),
        ),
        const SizedBox(height: 6),
        NexaryxGradientButton(
          key: const ValueKey('auth-signin-submit-btn'),
          label: s.authTabSignIn,
          icon: Icons.login_rounded,
          expanded: true,
          onPressed: (!ac.isConfigured || ac.isBusy) ? null : _submitSignIn,
        ),
        if (ac.isGoogleSignInAvailable) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const ValueKey('auth-google-btn'),
            onPressed: ac.isBusy ? null : _submitGoogle,
            icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
            label: Text(
              s.authGoogleSignInBtn,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSignUpForm(NexaryxPalette p, AuthController ac) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('auth-name-field'),
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: s.authDisplayNameLabel,
            prefixIcon: const Icon(Icons.badge_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('auth-email-field'),
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: s.authEmailLabel,
            prefixIcon: const Icon(Icons.email_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('auth-password-field'),
          controller: _passCtrl,
          obscureText: _obscurePass,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: s.authPasswordLabel,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscurePass = !_obscurePass),
              icon: Icon(
                _obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('auth-confirm-password-field'),
          controller: _confirmCtrl,
          obscureText: _obscurePass,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: s.authConfirmPasswordLabel,
            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 18),
          ),
        ),
        const SizedBox(height: 16),
        NexaryxGradientButton(
          key: const ValueKey('auth-signup-submit-btn'),
          label: s.authTabSignUp,
          icon: Icons.person_add_alt_1_rounded,
          expanded: true,
          onPressed: (!ac.isConfigured || ac.isBusy) ? null : _submitSignUp,
        ),
      ],
    );
  }

  Widget _buildResetForm(NexaryxPalette p, AuthController ac) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.authResetTitle,
          style: TextStyle(
            fontFamily: NexaryxTheme.displayFontOf(context),
            color: p.text,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.authResetBody,
          style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('auth-reset-email-field'),
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: s.authEmailLabel,
            prefixIcon: const Icon(Icons.email_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 14),
        NexaryxGradientButton(
          key: const ValueKey('auth-reset-submit-btn'),
          label: s.authSendResetBtn,
          icon: Icons.send_rounded,
          expanded: true,
          onPressed: (!ac.isConfigured || ac.isBusy) ? null : _submitReset,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _switchMode(_AuthMode.signIn),
            child: Text(s.authTabSignIn),
          ),
        ),
      ],
    );
  }
}

class _SegmentedModeBar extends StatelessWidget {
  const _SegmentedModeBar({
    required this.signInLabel,
    required this.signUpLabel,
    required this.isSignUp,
    required this.onSignIn,
    required this.onSignUp,
  });

  final String signInLabel;
  final String signUpLabel;
  final bool isSignUp;
  final VoidCallback onSignIn;
  final VoidCallback onSignUp;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentBtn(
              label: signInLabel,
              selected: !isSignUp,
              onTap: onSignIn,
              activeBg: p.gold,
              activeFg: t.onPrimary,
              inactiveFg: p.sub,
            ),
          ),
          Expanded(
            child: _SegmentBtn(
              key: const ValueKey('auth-tab-signup'),
              label: signUpLabel,
              selected: isSignUp,
              onTap: onSignUp,
              activeBg: p.gold,
              activeFg: t.onPrimary,
              inactiveFg: p.sub,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  const _SegmentBtn({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: NexaryxTheme.labelFontOf(context),
            color: selected ? activeFg : inactiveFg,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: p.text, fontSize: 12.2, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
