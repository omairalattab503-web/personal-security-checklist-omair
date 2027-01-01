import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_models.dart';
import '../sync/cloud_sync_models.dart';
import '../sync/sync_controller.dart';

/// Account Center managing pseudonymous profile, email verification,
/// opt-in Tier 2 Cloud Sync, password change, BackupCodec v2 export,
/// secure logout, and compliant in-app account deletion.
class AccountCenterScreen extends StatefulWidget {
  const AccountCenterScreen({
    super.key,
    required this.authController,
    required this.syncController,
    required this.strings,
    required this.onLogout,
    required this.onDeleteCloudAndLocal,
    required this.onExportBackupJson,
    this.onUpdateDisplayName,
    this.onWipeTier1Local,
  });

  final AuthController authController;
  final SyncController syncController;
  final AppStrings strings;
  final Future<void> Function({required bool wipeTier1}) onLogout;

  /// Deletes the 4 cloud documents first while Auth token is valid.
  /// Returns `true` if cloud deletion succeeded.
  final Future<bool> Function(String uid) onDeleteCloudAndLocal;

  final String Function() onExportBackupJson;
  final Future<void> Function(String name)? onUpdateDisplayName;
  final Future<void> Function()? onWipeTier1Local;

  @override
  State<AccountCenterScreen> createState() => _AccountCenterScreenState();
}

class _AccountCenterScreenState extends State<AccountCenterScreen> {
  bool _cloudDocsAlreadyDeleted = false;
  String? _statusMessage;
  bool _statusIsError = false;

  AppStrings get s => widget.strings;

  void _showStatus(String msg, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _statusMessage = msg;
      _statusIsError = isError;
    });
  }

  Future<void> _changePasswordDialog() async {
    final res = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _ChangePasswordDialog(strings: s),
    );
    if (res == null) return;
    final (currentPassword, newPassword) = res;
    final reauth = await widget.authController.reauthenticateWithPassword(currentPassword);
    if (!reauth.ok) {
      _showStatus(s.authErrorMessage(reauth.errorCode.name), isError: true);
    } else {
      final changed = await widget.authController.changePassword(newPassword);
      if (changed.ok) {
        _showStatus(s.accountPasswordChangedSnack);
      } else {
        _showStatus(s.authErrorMessage(changed.errorCode.name), isError: true);
      }
    }
  }

  Future<void> _exportBackup() async {
    final jsonText = widget.onExportBackupJson();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.accountExportDataTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 240),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: NexaryxPalette.of(context).line),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                jsonText,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontFamily: NexaryxTheme.monoFamily, fontSize: 11),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(s.copyJson),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    var wipeTier1 = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(s.accountLogoutDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.accountLogoutDialogBody),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: wipeTier1,
                onChanged: (v) => setModalState(() => wipeTier1 = v ?? false),
                title: Text(s.accountAlsoClearTier1Label, style: const TextStyle(fontSize: 12.5)),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
            FilledButton(
              key: const ValueKey('confirm-logout-btn'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.accountLogoutBtn),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await widget.onLogout(wipeTier1: wipeTier1);
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDeleteAccount(AuthUser user) async {
    final isGoogle = user.provider == AuthProviderKind.google;
    final res = await showDialog<(String, bool)>(
      context: context,
      builder: (_) => _DeleteAccountDialog(
        strings: s,
        isGoogle: isGoogle,
      ),
    );
    if (res == null) return;
    final (password, wipeTier1) = res;

    // Step 1: Mandatory recent re-authentication.
    final reauth = isGoogle
        ? await widget.authController.reauthenticateWithGoogle()
        : await widget.authController.reauthenticateWithPassword(password);
    if (!reauth.ok) {
      _showStatus(s.authErrorMessage(reauth.errorCode.name), isError: true);
      return;
    }

    // Step 2: Atomic 4-doc Firestore deletion while token is still valid.
    if (!_cloudDocsAlreadyDeleted) {
      final cloudDeleted = await widget.onDeleteCloudAndLocal(user.uid);
      if (!cloudDeleted) {
        _showStatus(s.migrationFailedBanner, isError: true);
        return;
      }
      _cloudDocsAlreadyDeleted = true;
    }

    // Step 3: Delete Firebase Auth user ONLY after cloud docs are confirmed removed.
    final delRes = await widget.authController.deleteCurrentUser();
    if (!delRes.ok) {
      // Partial-failure recovery state: never claim account deleted!
      _showStatus(s.accountDeletePartialFailure, isError: true);
      return;
    }

    // Step 4: Optional shared-device Tier 1 local wipe.
    if (wipeTier1 && widget.onWipeTier1Local != null) {
      await widget.onWipeTier1Local!();
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.accountDeletedSnack)),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.authController, widget.syncController]),
      builder: (context, _) {
        final ac = widget.authController;
        final sc = widget.syncController;
        final user = ac.currentUser;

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
            child: user == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(s.accountGuestTitle, style: TextStyle(color: p.text)),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                    children: [
                      if (_statusMessage != null) ...[
                        Container(
                          key: const ValueKey('account-status-banner'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: (_statusIsError ? p.advanced : p.essential)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: (_statusIsError ? p.advanced : p.essential)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            _statusMessage!,
                            style: TextStyle(color: p.text, fontSize: 12.2),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Profile header card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.panel,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: p.line),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: p.gold.withValues(alpha: 0.18),
                              child: Icon(Icons.person_outline_rounded, color: p.gold),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.displayName.isNotEmpty
                                        ? user.displayName
                                        : 'CYBERELLE',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: NexaryxTheme.displayFontOf(context),
                                      color: p.text,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (user.email != null)
                                    Text(
                                      user.email!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(color: p.sub, fontSize: 12),
                                    ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: (user.emailVerified ? p.essential : p.optional)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      user.emailVerified
                                          ? s.accountVerifiedBadge
                                          : s.accountUnverifiedBadge,
                                      style: TextStyle(
                                        color: user.emailVerified ? p.essential : p.optional,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (!user.emailVerified && user.provider == AuthProviderKind.emailPassword) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.optional.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: p.optional.withValues(alpha: 0.4)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.accountVerifyEmailBanner,
                                  style: TextStyle(color: p.text, fontSize: 12.2)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  OutlinedButton(
                                    onPressed: ac.isBusy
                                        ? null
                                        : () async {
                                            final r = await ac.sendEmailVerification();
                                            _showStatus(
                                              r.ok
                                                  ? s.accountVerificationSentSnack
                                                  : s.authErrorMessage(r.errorCode.name),
                                              isError: !r.ok,
                                            );
                                          },
                                    child: Text(s.accountResendVerification),
                                  ),
                                  TextButton(
                                    onPressed: ac.isBusy ? null : ac.refreshUser,
                                    child: Text(s.accountRefreshStatus),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Optional Cloud Sync card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.panel,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: p.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Material(
                              type: MaterialType.transparency,
                              child: SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: sc.syncEnabled,
                                onChanged: sc.isAvailable ? sc.setSyncEnabled : null,
                                title: Text(
                                  s.accountSyncToggleTitle,
                                  style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  s.accountSyncToggleSubtitle,
                                  style: TextStyle(color: p.sub, fontSize: 12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.accountSyncStatusLabel(sc.status.name),
                                    style: TextStyle(
                                      color: p.gold,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (sc.syncEnabled)
                                  TextButton.icon(
                                    onPressed: sc.status == SyncStatus.syncing ? null : sc.syncNow,
                                    icon: const Icon(Icons.sync_rounded, size: 16),
                                    label: Text(s.accountSyncNowBtn),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Security & Export actions
                      Container(
                        decoration: BoxDecoration(
                          color: p.panel,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: p.line),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              if (user.provider == AuthProviderKind.emailPassword)
                                ListTile(
                                  leading: Icon(Icons.lock_reset_rounded, color: p.gold),
                                  title: Text(s.accountChangePasswordTitle),
                                  trailing: const Icon(Icons.chevron_right_rounded),
                                  onTap: _changePasswordDialog,
                                ),
                              ListTile(
                                leading: Icon(Icons.download_rounded, color: p.gold),
                                title: Text(s.accountExportDataTitle),
                                subtitle: Text(s.accountExportDataSubtitle,
                                    style: const TextStyle(fontSize: 11.5)),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: _exportBackup,
                              ),
                              ListTile(
                                key: const ValueKey('account-logout-tile'),
                                leading: Icon(Icons.logout_rounded, color: p.text),
                                title: Text(s.accountLogoutBtn),
                                onTap: _confirmLogout,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Danger zone: In-app account deletion
                      OutlinedButton.icon(
                        key: const ValueKey('account-delete-btn'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.advanced,
                          side: BorderSide(color: p.advanced.withValues(alpha: 0.6)),
                        ),
                        onPressed: ac.isBusy ? null : () => _confirmDeleteAccount(user),
                        icon: const Icon(Icons.delete_forever_outlined, size: 18),
                        label: Text(
                          s.accountDeleteTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.strings});
  final AppStrings strings;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _curCtrl = TextEditingController();
  final _newCtrl = TextEditingController();

  @override
  void dispose() {
    _curCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return AlertDialog(
      title: Text(s.accountChangePasswordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _curCtrl,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: s.accountCurrentPasswordLabel),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _newCtrl,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: s.accountNewPasswordLabel),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, (_curCtrl.text, _newCtrl.text)),
          child: Text(s.save),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({
    required this.strings,
    required this.isGoogle,
  });

  final AppStrings strings;
  final bool isGoogle;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passCtrl = TextEditingController();
  bool _wipeTier1 = false;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return AlertDialog(
      title: Text(s.accountDeleteTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.accountDeleteSubtitle),
            if (!widget.isGoogle) ...[
              const SizedBox(height: 12),
              Text(s.accountDeleteReauthHint, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('delete-reauth-password-field'),
                controller: _passCtrl,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: s.authPasswordLabel),
              ),
            ],
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _wipeTier1,
              onChanged: (v) => setState(() => _wipeTier1 = v ?? false),
              title: Text(s.accountAlsoClearTier1Label, style: const TextStyle(fontSize: 12.2)),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          key: const ValueKey('confirm-delete-account-btn'),
          style: FilledButton.styleFrom(
            backgroundColor: NexaryxPalette.of(context).advanced,
          ),
          onPressed: () => Navigator.pop(context, (_passCtrl.text, _wipeTier1)),
          child: Text(s.accountDeleteConfirmBtn),
        ),
      ],
    );
  }
}
