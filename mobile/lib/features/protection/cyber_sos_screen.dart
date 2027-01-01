import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/security/screen_security_service.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import 'cyber_sos_catalog.dart';
import 'incident_workflow_screen.dart';
import 'protection_controller.dart';
import 'protection_models.dart';

/// Calm, offline-first Digital Incident Response Center (**Cyber SOS**).
///
/// Safety & privacy guarantees:
/// - No flashy animations in stressful situations.
/// - Zero invented emergency numbers.
/// - Explicit confirmation dialog before opening dialer or SMS composer.
/// - Encrypted local storage only; never sends incident data to Gemini.
class CyberSosScreen extends StatelessWidget {
  const CyberSosScreen({
    super.key,
    required this.protectionController,
    this.onCallPhone,
    this.onShareSms,
  });

  final ProtectionController protectionController;
  final Future<bool> Function(String phone)? onCallPhone;
  final Future<bool> Function(String body, {String? phoneNumber})? onShareSms;

  Future<void> _confirmAndCall(
    BuildContext context,
    String phone,
    String label,
  ) async {
    final s = protectionController.appController.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.p3SosConfirmCallTitle),
        content: Text(s.p3SosConfirmCallBody('$label: $phone')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.call_rounded, size: 17),
            label: Text(label),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final launcher = onCallPhone ?? LinkLauncher.openDialer;
    final launched = await launcher(phone);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
    }
  }

  Future<void> _showMessagePreview(
    BuildContext context, {
    IncidentCategory? category,
  }) async {
    final pc = protectionController;
    final s = pc.appController.strings;
    final isAr = pc.appController.isAr;
    final msg = pc.buildPreparedSosMessage(isAr: isAr, category: category);
    final trustedPhone = pc.trustedContact.contactPhone.trim();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.p3SosPreviewTitle),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.p3SosPreviewNote,
                style: TextStyle(fontSize: 12.2, height: 1.45),
              ),
              const SizedBox(height: 10),
              SelectableText(
                msg,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: msg));
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(s.p3SosCopiedSnack)));
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(s.p3SosCopyBtn),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final sender = onShareSms ?? LinkLauncher.openSmsComposer;
              final ok = await sender(
                msg,
                phoneNumber: trustedPhone.isEmpty ? null : trustedPhone,
              );
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
              }
            },
            icon: const Icon(Icons.sms_outlined, size: 16),
            label: Text(s.p3SosOpenSmsBtn),
          ),
        ],
      ),
    );
  }

  Future<void> _openContactSheet(BuildContext context) async {
    final pc = protectionController;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TrustedContactSheet(protectionController: pc),
    );
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final pc = protectionController;
    final s = pc.appController.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.p3SosDeleteAllConfirmTitle),
        content: Text(s.p3SosDeleteAllConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.p3SosDeleteAllBtn),
          ),
        ],
      ),
    );
    if (ok == true) {
      await pc.deleteAllIncidentData();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(s.p3SosDeletedAllSnack)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final pc = protectionController;

    return ListenableBuilder(
      listenable: Listenable.merge([pc, pc.appController]),
      builder: (context, _) {
        final s = pc.appController.strings;
        final isAr = pc.appController.isAr;
        final contact = pc.trustedContact;

        return ScreenSecurityScope(
          token: 'cyber_sos_screen',
          child: Scaffold(
          appBar: AppBar(
            title: Text(
              s.p3SosTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              // Physical danger & scope notice (calm, direct)
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                borderColor: p.optional.withValues(alpha: 0.55),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined, color: p.optional, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.p3SosNotEmergencyNotice,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 12.6,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _MiniBadge(
                          icon: Icons.wifi_off_rounded,
                          label: s.p3SosOfflineBadge,
                          color: p.essential,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Trusted Contact & Local Emergency Integration
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.contact_emergency_outlined,
                            color: p.gold, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.p3SosContactCardTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (!contact.isConfigured)
                      Text(
                        s.p3SosContactNotSet,
                        style: TextStyle(
                          color: p.sub,
                          fontSize: 12.2,
                          height: 1.45,
                        ),
                      )
                    else ...[
                      if (contact.hasTrustedContact)
                        Text(
                          '${contact.contactName.isEmpty ? s.p3SosTrustedNameLabel : contact.contactName} · ${contact.contactPhone}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (contact.hasEmergencyNumber)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '${VerifiedCountryPreset.byCode(contact.countryCode).name(isAr)} · ${contact.localEmergencyNumber}',
                            style: TextStyle(color: p.sub, fontSize: 12.2),
                          ),
                        ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openContactSheet(context),
                          icon: Icon(
                            contact.isConfigured
                                ? Icons.edit_outlined
                                : Icons.add_rounded,
                            size: 16,
                          ),
                          label: Text(
                            contact.isConfigured
                                ? s.p3SosEditContact
                                : s.p3SosConfigureContact,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (contact.hasTrustedContact)
                          FilledButton.icon(
                            onPressed: () => _confirmAndCall(
                              context,
                              contact.contactPhone,
                              s.p3SosCallTrustedBtn,
                            ),
                            icon: const Icon(Icons.call_rounded, size: 16),
                            label: Text(
                              s.p3SosCallTrustedBtn,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (contact.hasEmergencyNumber)
                          FilledButton.icon(
                            onPressed: () => _confirmAndCall(
                              context,
                              contact.localEmergencyNumber,
                              s.p3SosCallEmergencyBtn,
                            ),
                            icon: const Icon(Icons.emergency_outlined, size: 16),
                            label: Text(
                              s.p3SosCallEmergencyBtn,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => _showMessagePreview(context),
                          icon: const Icon(Icons.sms_outlined, size: 16),
                          label: Text(
                            s.p3SosPreviewShareBtn,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 6 Incident Categories
              Text(
                s.p3SosWorkflowsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final cat in CyberSosCatalog.all) ...[
                Builder(
                  builder: (context) {
                    final session = pc.activeSessionFor(cat.id);
                    final hasSession = session != null;
                    final checkableTotal = cat.checkableSteps.length;
                    final doneCount = session?.completedStepIds.length ?? 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => IncidentWorkflowScreen(
                                category: cat,
                                protectionController: pc,
                                onShareSosMessage: () => _showMessagePreview(
                                  context,
                                  category: cat,
                                ),
                              ),
                            ),
                          );
                        },
                        child: NexaryxCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: cat.isBlackmailCategory
                              ? p.advanced.withValues(alpha: 0.45)
                              : p.line,
                          child: Row(
                            children: [
                              CyberelleArtBadge(
                                assetPath: CyberelleAssets.cyberSos(cat.id),
                                size: 48,
                                radius: 13,
                                fallbackIcon: cat.icon,
                                fallbackColors: cat.isBlackmailCategory
                                    ? [p.advanced, p.goldDeep]
                                    : p.heroGradient,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          cat.title(isAr),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                        if (hasSession)
                                          _MiniBadge(
                                            icon: Icons.bookmark_added_outlined,
                                            label:
                                                '${s.p3SosActiveSessionBadge} ($doneCount/$checkableTotal)',
                                            color: p.essential,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      cat.subtitle(isAr),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.sub,
                                        fontSize: 12,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                isAr
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                color: p.sub,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],

              const SizedBox(height: 12),

              // Privacy & Local Data Control
              NexaryxCard(
                padding: const EdgeInsets.all(14),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.privacy_tip_outlined,
                            color: p.gold, size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.p3SosPrivacyTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.p3SosPrivacyBody,
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: pc.incidentSessions.isEmpty
                          ? null
                          : () => _confirmDeleteAll(context),
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: Text(
                        s.p3SosDeleteAllBtn,
                        style: const TextStyle(fontSize: 12),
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
  }
}

class _TrustedContactSheet extends StatefulWidget {
  const _TrustedContactSheet({required this.protectionController});

  final ProtectionController protectionController;

  @override
  State<_TrustedContactSheet> createState() => _TrustedContactSheetState();
}

class _TrustedContactSheetState extends State<_TrustedContactSheet> {
  late String _countryCode;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emergencyCtrl;
  late final TextEditingController _msgCtrl;

  @override
  void initState() {
    super.initState();
    final cfg = widget.protectionController.trustedContact;
    _countryCode = cfg.countryCode;
    _nameCtrl = TextEditingController(text: cfg.contactName);
    _phoneCtrl = TextEditingController(text: cfg.contactPhone);
    _emergencyCtrl = TextEditingController(text: cfg.localEmergencyNumber);
    _msgCtrl = TextEditingController(text: cfg.customMessage);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emergencyCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pc = widget.protectionController;
    final s = pc.appController.strings;
    final isAr = pc.appController.isAr;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        4,
        18,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.p3SosContactCardTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: VerifiedCountryPreset.byCode(_countryCode).code,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: s.p3SosCountryLabel,
              ),
              items: [
                for (final preset in VerifiedCountryPreset.presets)
                  DropdownMenuItem(
                    value: preset.code,
                    child: Text(
                      preset.emergencyNumber.isEmpty
                          ? preset.name(isAr)
                          : '${preset.name(isAr)} (${preset.emergencyNumber})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _countryCode = val;
                  final preset = VerifiedCountryPreset.byCode(val);
                  if (preset.emergencyNumber.isNotEmpty) {
                    _emergencyCtrl.text = preset.emergencyNumber;
                  }
                });
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emergencyCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: s.p3SosLocalEmergencyLabel,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: s.p3SosTrustedNameLabel,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: s.p3SosTrustedPhoneLabel,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _msgCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: s.p3SosCustomMessageLabel,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () async {
                    await pc.saveTrustedContact(
                      TrustedContactConfiguration(
                        contactName: _nameCtrl.text,
                        contactPhone:
                            LinkLauncher.sanitizePhoneNumber(_phoneCtrl.text),
                        countryCode: _countryCode,
                        localEmergencyNumber: LinkLauncher.sanitizePhoneNumber(
                            _emergencyCtrl.text),
                        customMessage: _msgCtrl.text,
                      ),
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(s.p3SosSaveContactBtn),
                ),
                if (pc.trustedContact.isConfigured)
                  TextButton(
                    onPressed: () async {
                      await pc.deleteTrustedContact();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Text(s.p3SosDeleteContact),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10.6,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
