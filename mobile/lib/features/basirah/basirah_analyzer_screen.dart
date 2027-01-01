import 'package:flutter/material.dart';

import '../../core/security/screen_security_service.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'basirah_analysis_models.dart';
import 'basirah_analysis_result_screen.dart';
import 'basirah_intelligence_controller.dart';
import 'basirah_privacy_guard.dart';
import 'basirah_scenarios_screen.dart';
import 'basirah_status_helper.dart';

/// Unified analyzer screen supporting Message, Link (offline Layer 1/2 + optional
/// Layer 3 AI), Situation, and optional Multimodal Screenshot analysis.
class BasirahAnalyzerScreen extends StatefulWidget {
  const BasirahAnalyzerScreen({
    super.key,
    required this.intelligenceController,
    this.initialMode = AnalysisType.message,
    this.initialText,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
  });

  final BasirahIntelligenceController intelligenceController;
  final AnalysisType initialMode;
  final String? initialText;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;

  @override
  State<BasirahAnalyzerScreen> createState() => _BasirahAnalyzerScreenState();
}

class _BasirahAnalyzerScreenState extends State<BasirahAnalyzerScreen> {
  late AnalysisType _mode;
  final _textCtrl = TextEditingController();
  final _contextCtrl = TextEditingController();
  bool _consentChecked = false;
  bool _aiLinkContext = false;
  PickedScreenshot? _screenshot;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    if (widget.initialText != null && widget.initialText!.trim().isNotEmpty) {
      _textCtrl.text = widget.initialText!.trim();
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _contextCtrl.dispose();
    super.dispose();
  }

  void _openReport(BasirahAnalysisReport report) {
    final s = widget.intelligenceController.basirahController.appController.strings;
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahAnalysisResultScreen(
          report: report,
          strings: s,
          onOpenSectionSlug: widget.onOpenSectionSlug,
          onOpenCyberSosId: widget.onOpenCyberSosId,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final ic = widget.intelligenceController;
    final raw = _textCtrl.text.trim();
    BasirahAnalysisReport? report;

    if (_mode == AnalysisType.link) {
      if (raw.isEmpty) return;
      final useAi = _aiLinkContext && _consentChecked && ic.isAiReady;
      report = await ic.analyzeLink(
        raw,
        contextNote: _contextCtrl.text.trim(),
        includeAiContext: useAi,
      );
    } else if (_mode == AnalysisType.message) {
      if (raw.isEmpty || !_consentChecked) return;
      report = await ic.analyzeMessage(raw);
    } else if (_mode == AnalysisType.situation) {
      if (raw.isEmpty || !_consentChecked) return;
      report = await ic.analyzeSituation(raw);
    } else if (_mode == AnalysisType.screenshot) {
      if (_screenshot == null || !_consentChecked || !ic.modelSupportsImages) {
        return;
      }
      final picked = _screenshot!;
      try {
        report = await ic.analyzeScreenshot(
          screenshot: picked,
          optionalNote: _contextCtrl.text.trim(),
        );
      } finally {
        if (mounted) {
          setState(() {
            _screenshot = null;
            _consentChecked = false;
          });
        }
      }
    }

    if (report != null && mounted) {
      _openReport(report);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ic = widget.intelligenceController;

    return ListenableBuilder(
      listenable: Listenable.merge([
        ic,
        ic.basirahController,
        ic.basirahController.appController,
      ]),
      builder: (context, _) {
        final s = ic.basirahController.appController.strings;
        final isLink = _mode == AnalysisType.link;
        final isScreenshot = _mode == AnalysisType.screenshot;
        final needsAi = !isLink || _aiLinkContext;
        final aiReady = ic.isAiReady;
        final previewRedaction = _textCtrl.text.trim().isEmpty
            ? null
            : BasirahPrivacyGuard.redactSensitiveData(_textCtrl.text);

        final canRun = !ic.isAnalyzing &&
            (isLink
                ? (_textCtrl.text.trim().isNotEmpty &&
                    (!_aiLinkContext || (_consentChecked && aiReady)))
                : isScreenshot
                    ? (_screenshot != null &&
                        _consentChecked &&
                        aiReady &&
                        ic.modelSupportsImages)
                    : (_textCtrl.text.trim().isNotEmpty &&
                        _consentChecked &&
                        aiReady));

        final title = switch (_mode) {
          AnalysisType.message => s.p4AnalyzeMessageTitle,
          AnalysisType.link => s.p4AnalyzeLinkTitle,
          AnalysisType.situation => s.p4AnalyzeSituationTitle,
          AnalysisType.screenshot => s.p4ScreenshotTitle,
        };

        return ScreenSecurityScope(
          token: 'basirah_analyzer_screen',
          child: Scaffold(
          appBar: AppBar(
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              // Mode switcher chips
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in [
                    (AnalysisType.message, s.p4AnalyzeMessageTitle, Icons.sms_outlined),
                    (AnalysisType.link, s.p4AnalyzeLinkTitle, Icons.link_rounded),
                    (AnalysisType.situation, s.p4AnalyzeSituationTitle, Icons.psychology_outlined),
                    (AnalysisType.screenshot, s.p4ScreenshotTitle, Icons.image_outlined),
                  ])
                    ChoiceChip(
                      avatar: Icon(m.$3, size: 15),
                      label: Text(m.$2, style: const TextStyle(fontSize: 11.5)),
                      selected: _mode == m.$1,
                      onSelected: ic.isAnalyzing
                          ? null
                          : (_) => setState(() {
                                _mode = m.$1;
                                _consentChecked = false;
                              }),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Offline / unconfigured banner when AI is required
              if (needsAi && !aiReady)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: NexaryxCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: p.optional.withValues(alpha: 0.55),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.p4OfflineFallbackNotice,
                          style: TextStyle(color: p.text, fontSize: 12.4, height: 1.5),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => setState(() => _mode = AnalysisType.link),
                              icon: const Icon(Icons.link_rounded, size: 16),
                              label: Text(s.p4RunLocalLinkBtn, style: const TextStyle(fontSize: 11.5)),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  FadeSlideRoute<void>(
                                    builder: (_) => BasirahScenariosScreen(
                                      intelligenceController: ic,
                                      onOpenSectionSlug: widget.onOpenSectionSlug,
                                      onOpenCyberSosId: widget.onOpenCyberSosId,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.school_outlined, size: 16),
                              label: Text(s.p4ScenariosTitle, style: const TextStyle(fontSize: 11.5)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

              // Screenshot mode input
              if (isScreenshot) ...[
                if (!ic.modelSupportsImages && aiReady)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: NexaryxCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: p.optional.withValues(alpha: 0.55),
                      child: Text(
                        s.p4ModelNoImagesNotice,
                        style: TextStyle(color: p.text, fontSize: 12.5, height: 1.5),
                      ),
                    ),
                  ),
                NexaryxCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_screenshot != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 220),
                            child: Image.memory(
                              _screenshot!.bytes,
                              fit: BoxFit.contain,
                              width: double.infinity,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: ic.isAnalyzing
                                ? null
                                : () async {
                                    final picked = await ic.pickScreenshot();
                                    if (picked != null && mounted) {
                                      setState(() => _screenshot = picked);
                                    }
                                  },
                            icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                            label: Text(s.p4PickImageBtn, style: const TextStyle(fontSize: 12)),
                          ),
                          if (_screenshot != null)
                            TextButton(
                              onPressed: () => setState(() => _screenshot = null),
                              child: Text(s.cancel),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _contextCtrl,
                        maxLines: 2,
                        maxLength: 500,
                        decoration: InputDecoration(
                          hintText: s.p4InputLinkContextHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Text input card for Message / Link / Situation
                NexaryxCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _textCtrl,
                        maxLines: isLink ? 2 : 6,
                        maxLength: isLink
                            ? BasirahPrivacyGuard.maxUrlChars
                            : _mode == AnalysisType.situation
                                ? BasirahPrivacyGuard.maxSituationChars
                                : BasirahPrivacyGuard.maxMessageChars,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: isLink
                              ? s.p4InputLinkHint
                              : _mode == AnalysisType.situation
                                  ? s.p4InputSituationHint
                                  : s.p4InputMessageHint,
                        ),
                      ),
                      if (previewRedaction != null &&
                          previewRedaction.redactionsCount > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.privacy_tip_outlined,
                                color: p.essential, size: 16),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.p4RedactionBadge(
                                    previewRedaction.redactionsCount),
                                style: TextStyle(
                                  color: p.essential,
                                  fontSize: 11.6,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (isLink) ...[
                        const SizedBox(height: 10),
                        Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _aiLinkContext,
                            onChanged: aiReady
                                ? (v) => setState(() {
                                      _aiLinkContext = v;
                                      if (!v) _consentChecked = false;
                                    })
                                : null,
                            title: Text(
                              s.p4AiContextToggle,
                              style: const TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (_aiLinkContext)
                          TextField(
                            controller: _contextCtrl,
                            maxLines: 2,
                            maxLength: 500,
                            decoration: InputDecoration(
                              hintText: s.p4InputLinkContextHint,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Explicit privacy consent checkbox before external AI transmission
              if (needsAi)
                NexaryxCard(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  borderColor: p.stroke,
                  child: Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _consentChecked,
                      onChanged: (v) => setState(() => _consentChecked = v == true),
                      title: Text(
                        isScreenshot
                            ? s.p4ConsentImageCheckbox
                            : s.p4ConsentCheckbox,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 11.8,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ),
                ),

              // Error banner (never exposes secrets)
              if (ic.lastErrorState != null) ...[
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final (label, icon, color) =
                        basirahConnectionVisual(ic.lastErrorState!, s, p);
                    return NexaryxCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: color.withValues(alpha: 0.45),
                      child: Row(
                        children: [
                          Icon(icon, color: color, size: 19),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                color: color,
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],

              const SizedBox(height: 14),

              // Action / Cancel buttons
              if (ic.isAnalyzing)
                Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.p4AnalyzingLabel,
                        style: TextStyle(color: p.sub, fontWeight: FontWeight.w600),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: ic.cancelActiveAnalysis,
                      child: Text(s.p4CancelAnalysisBtn),
                    ),
                  ],
                )
              else
                FilledButton.icon(
                  onPressed: canRun ? _submit : null,
                  icon: Icon(
                    isLink && !_aiLinkContext
                        ? Icons.security_rounded
                        : Icons.auto_awesome_rounded,
                    size: 18,
                  ),
                  label: Text(
                    isLink && !_aiLinkContext
                        ? s.p4RunLocalLinkBtn
                        : s.p4RunAnalysisBtn,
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
