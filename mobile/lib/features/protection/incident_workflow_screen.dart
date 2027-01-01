import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/security/screen_security_service.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/cyberelle_art.dart';
import '../../core/widgets/design_system.dart';
import 'protection_controller.dart';
import 'protection_models.dart';

/// Calm step-by-step response workflow for a specific Cyber SOS incident category.
class IncidentWorkflowScreen extends StatefulWidget {
  const IncidentWorkflowScreen({
    super.key,
    required this.category,
    required this.protectionController,
    this.onShareSosMessage,
  });

  final IncidentCategory category;
  final ProtectionController protectionController;
  final VoidCallback? onShareSosMessage;

  @override
  State<IncidentWorkflowScreen> createState() => _IncidentWorkflowScreenState();
}

class _IncidentWorkflowScreenState extends State<IncidentWorkflowScreen> {
  final _noteCtrl = TextEditingController();
  IncidentSession? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initSession();
    });
  }

  Future<void> _initSession() async {
    final session = await widget.protectionController
        .startOrResumeSession(widget.category.id);
    if (!mounted) return;
    setState(() {
      _session = session;
      _noteCtrl.text = session.privateNote;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final pc = widget.protectionController;
    final cat = widget.category;

    return ListenableBuilder(
      listenable: Listenable.merge([pc, pc.appController]),
      builder: (context, _) {
        final s = pc.appController.strings;
        final isAr = pc.appController.isAr;
        final liveSession = pc.activeSessionFor(cat.id) ?? _session;

        Widget buildPhaseSection({
          required String title,
          required IncidentPhase phase,
          required Color accent,
          required IconData icon,
          bool checkable = false,
        }) {
          final steps = cat.stepsInPhase(phase);
          if (steps.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: NexaryxCard(
              padding: const EdgeInsets.all(14),
              borderColor: phase == IncidentPhase.avoid
                  ? p.advanced.withValues(alpha: 0.4)
                  : p.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: accent, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final step in steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: checkable && liveSession != null
                          ? InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () =>
                                  pc.toggleSessionStep(liveSession.id, step.id),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Icon(
                                      liveSession.completedStepIds
                                              .contains(step.id)
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      color: liveSession.completedStepIds
                                              .contains(step.id)
                                          ? p.essential
                                          : p.sub,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          step.title(isAr),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: p.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          step.detail(isAr),
                                          style: TextStyle(
                                            color: p.sub,
                                            fontSize: 12.2,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '• ',
                                  style: TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        step.title(isAr),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          color: p.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        step.detail(isAr),
                                        style: TextStyle(
                                          color: p.sub,
                                          fontSize: 12.2,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                ],
              ),
            ),
          );
        }

        return ScreenSecurityScope(
          token: 'incident_workflow_screen',
          child: Scaffold(
          appBar: AppBar(
            title: Text(
              cat.title(isAr),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (widget.onShareSosMessage != null)
                IconButton(
                  tooltip: s.p3SosPreviewShareBtn,
                  onPressed: widget.onShareSosMessage,
                  icon: Icon(Icons.sms_outlined, color: p.gold),
                ),
            ],
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                  children: [
                    // Calm intro card
                    NexaryxCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: p.stroke,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CyberelleArtBadge(
                            assetPath: CyberelleAssets.cyberSos(cat.id),
                            size: 46,
                            radius: 13,
                            fallbackIcon: cat.icon,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              cat.summary(isAr),
                              style: TextStyle(
                                color: p.text,
                                fontSize: 13.0,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Mandatory Blackmail & Sextortion Safety Banner
                    if (cat.isBlackmailCategory) ...[
                      NexaryxCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: p.advanced.withValues(alpha: 0.65),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.shield_rounded,
                                    color: p.advanced, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.p3SosBlackmailBannerTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(color: p.advanced),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.p3SosBlackmailBannerBody,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 12.6,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Mandatory Minors / Child-Protection Notice
                    if (cat.hasMinorSafetyNotice) ...[
                      NexaryxCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: p.optional.withValues(alpha: 0.65),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.child_care_rounded,
                                    color: p.optional, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.p3SosMinorBannerTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(color: p.optional),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.p3SosMinorBannerBody,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 12.4,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 1. Immediate safety assessment
                    buildPhaseSection(
                      title: s.p3SosImmediateSafetyTitle,
                      phase: IncidentPhase.immediateSafety,
                      accent: p.optional,
                      icon: Icons.health_and_safety_outlined,
                    ),
                    if (liveSession != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: NexaryxCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: Material(
                            type: MaterialType.transparency,
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: liveSession.immediateSafetyConfirmed,
                              onChanged: (v) => pc.setImmediateSafetyConfirmed(
                                  liveSession.id, v),
                              title: Text(
                                s.p3SosImmediateSafetyConfirm,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // 2. Do First (checkable)
                    buildPhaseSection(
                      title: s.p3SosDoFirstTitle,
                      phase: IncidentPhase.doFirst,
                      accent: p.gold,
                      icon: Icons.looks_one_outlined,
                      checkable: true,
                    ),

                    // 3. What to avoid
                    buildPhaseSection(
                      title: s.p3SosAvoidTitle,
                      phase: IncidentPhase.avoid,
                      accent: p.advanced,
                      icon: Icons.block_rounded,
                    ),

                    // 4. Safe evidence preservation (checkable)
                    buildPhaseSection(
                      title: s.p3SosEvidenceTitle,
                      phase: IncidentPhase.preserveEvidence,
                      accent: p.info,
                      icon: Icons.inventory_2_outlined,
                      checkable: true,
                    ),

                    // 5. Recovery guidance (checkable)
                    buildPhaseSection(
                      title: s.p3SosRecoveryTitle,
                      phase: IncidentPhase.recovery,
                      accent: p.essential,
                      icon: Icons.build_circle_outlined,
                      checkable: true,
                    ),

                    // Official external recovery links (badged: Requires internet)
                    if (cat.recoveryLinks.isNotEmpty) ...[
                      NexaryxCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  s.p3SosOfficialLinksTitle,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: p.info.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    s.p3SosRequiresInternetBadge,
                                    style: TextStyle(
                                      color: p.info,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final link in cat.recoveryLinks)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final ok =
                                        await LinkLauncher.openExternal(link.url);
                                    if (!ok && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(SnackBar(
                                            content: Text(s.openLinkFailed)));
                                    }
                                  },
                                  icon: const Icon(Icons.open_in_new_rounded,
                                      size: 16),
                                  label: Text(
                                    link.label(isAr),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 6. Reporting options
                    buildPhaseSection(
                      title: s.p3SosReportingTitle,
                      phase: IncidentPhase.reporting,
                      accent: p.goldDeep,
                      icon: Icons.report_outlined,
                    ),

                    // 7. Recovery & prevention checklist (checkable)
                    buildPhaseSection(
                      title: s.p3SosPreventionTitle,
                      phase: IncidentPhase.prevention,
                      accent: p.essential,
                      icon: Icons.verified_user_outlined,
                      checkable: true,
                    ),

                    // Encrypted private note
                    if (liveSession != null) ...[
                      NexaryxCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: p.stroke,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.p3SosNoteTitle,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.p3SosNoteWarning,
                              style: TextStyle(
                                color: p.sub,
                                fontSize: 11.6,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _noteCtrl,
                              maxLines: 3,
                              decoration: InputDecoration(
                                hintText: s.p3SosNoteTitle,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: () async {
                                    await pc.updateSessionNote(
                                        liveSession.id, _noteCtrl.text);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(SnackBar(
                                            content:
                                                Text(s.p3SosNoteSavedSnack)));
                                    }
                                  },
                                  icon: const Icon(Icons.lock_outline_rounded,
                                      size: 16),
                                  label: Text(
                                    s.p3SosSaveNoteBtn,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await pc.deleteIncidentSession(
                                        liveSession.id);
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  },
                                  icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16),
                                  label: Text(
                                    s.p3SosDeleteSessionBtn,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        );
      },
    );
  }
}
