import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/design_system.dart';
import '../account/account_coordinator.dart';

/// Step 4 of Onboarding — Account creation / Sign In / Guest Mode paired with
/// concise Privacy First highlights. Reuses Phase 02 `AccountScopeProvider`.
class OnboardingAccountStep extends StatefulWidget {
  const OnboardingAccountStep({
    super.key,
    required this.strings,
    required this.onContinueAsGuest,
  });

  final AppStrings strings;
  final VoidCallback onContinueAsGuest;

  @override
  State<OnboardingAccountStep> createState() => _OnboardingAccountStepState();
}

class _OnboardingAccountStepState extends State<OnboardingAccountStep> {
  bool _cancelledNote = false;
  bool _busy = false;

  Future<void> _openAuth({required bool signUp}) async {
    final coord = AccountScopeProvider.maybeOf(context);
    if (coord == null || _busy) {
      widget.onContinueAsGuest();
      return;
    }
    setState(() {
      _busy = true;
      _cancelledNote = false;
    });
    try {
      await coord.openAuthFlow(context, initialSignUp: signUp);
      if (!mounted) return;
      if (coord.authController.currentUser == null) {
        setState(() => _cancelledNote = true);
      } else {
        widget.onContinueAsGuest();
      }
    } catch (_) {
      if (mounted) setState(() => _cancelledNote = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = widget.strings;
    final coord = AccountScopeProvider.maybeOf(context);
    final signedInUser = coord?.authController.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: p.heroGradient,
                ),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.obAccountTitle,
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
            s.obAccountSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 13.4,
              color: p.sub,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),

          // Privacy First highlights card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.stroke),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_user_rounded, size: 18, color: p.essential),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.obPrivacyCardTitle,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 14.2,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _PrivacyBullet(icon: Icons.lock_outline_rounded, text: s.obPrivacyPointLocal),
                const SizedBox(height: 8),
                _PrivacyBullet(icon: Icons.visibility_off_outlined, text: s.obPrivacyPointNoGender),
                const SizedBox(height: 8),
                _PrivacyBullet(icon: Icons.cloud_done_outlined, text: s.obPrivacyPointOptionalSync),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (signedInUser != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.essential.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.essential.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: p.essential, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      signedInUser.displayName.isNotEmpty
                          ? '${s.obSignedInReady}: ${signedInUser.displayName}'
                          : s.obSignedInReady,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (coord != null) ...[
              NexaryxGradientButton(
                key: const ValueKey('ob-create-account-btn'),
                expanded: true,
                label: s.obCreateAccountBtn,
                icon: Icons.person_add_alt_1_rounded,
                onPressed: _busy ? null : () => _openAuth(signUp: true),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const ValueKey('ob-signin-btn'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: BorderSide(color: p.stroke),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _busy ? null : () => _openAuth(signUp: false),
                icon: Icon(Icons.login_rounded, color: p.text, size: 19),
                label: Text(
                  s.obSignInBtn,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.labelFontOf(context),
                    color: p.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextButton.icon(
              key: const ValueKey('ob-continue-guest-btn'),
              style: TextButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
              ),
              onPressed: _busy ? null : widget.onContinueAsGuest,
              icon: Icon(Icons.explore_outlined, color: p.gold, size: 19),
              label: Text(
                s.obContinueGuestBtn,
                style: TextStyle(
                  fontFamily: NexaryxTheme.labelFontOf(context),
                  color: p.gold,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],

          if (_cancelledNote) ...[
            const SizedBox(height: 8),
            Text(
              s.obAuthCancelledNote,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.sub,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrivacyBullet extends StatelessWidget {
  const _PrivacyBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: p.gold),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 12.2,
              color: p.text,
              height: 1.42,
            ),
          ),
        ),
      ],
    );
  }
}
