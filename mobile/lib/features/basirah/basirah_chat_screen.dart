import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_markdown.dart';
import 'basirah_analysis_history_screen.dart';
import 'basirah_analysis_models.dart';
import 'basirah_analyzer_screen.dart';
import 'basirah_controller.dart';
import 'basirah_intelligence_controller.dart';
import 'basirah_models.dart';
import 'basirah_privacy_guard.dart';
import 'basirah_scenarios_screen.dart';
import 'basirah_settings_screen.dart';
import 'basirah_status_helper.dart';
import 'basirah_system_prompt.dart';

/// Full conversational Arabic RTL / English LTR interface for BASIRAH AI (`بصيرة`).
class BasirahChatScreen extends StatefulWidget {
  const BasirahChatScreen({
    super.key,
    required this.basirahController,
    this.intelligenceController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
    this.embedded = false,
  });

  final BasirahController basirahController;
  final BasirahIntelligenceController? intelligenceController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;
  final bool embedded;

  @override
  State<BasirahChatScreen> createState() => _BasirahChatScreenState();
}

class _BasirahChatScreenState extends State<BasirahChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  BasirahIntelligenceController? _ownedIntel;
  int _lastMsgCount = 0;

  BasirahIntelligenceController get _intel {
    if (widget.intelligenceController != null) {
      return widget.intelligenceController!;
    }
    if (_ownedIntel == null) {
      final ctrl = BasirahIntelligenceController(
        basirahController: widget.basirahController,
      );
      ctrl.init();
      _ownedIntel = ctrl;
    }
    return _ownedIntel!;
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _ownedIntel?.dispose();
    super.dispose();
  }

  void _openAnalyzer(AnalysisType mode) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahAnalyzerScreen(
          intelligenceController: _intel,
          initialMode: mode,
          onOpenSectionSlug: widget.onOpenSectionSlug,
          onOpenCyberSosId: widget.onOpenCyberSosId,
        ),
      ),
    );
  }

  void _openScenarios() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahScenariosScreen(
          intelligenceController: _intel,
          onOpenSectionSlug: widget.onOpenSectionSlug,
          onOpenCyberSosId: widget.onOpenCyberSosId,
        ),
      ),
    );
  }

  void _openHistory() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahAnalysisHistoryScreen(
          intelligenceController: _intel,
          onOpenSectionSlug: widget.onOpenSectionSlug,
          onOpenCyberSosId: widget.onOpenCyberSosId,
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || widget.basirahController.isSending) return;

    final s = widget.basirahController.appController.strings;
    final redaction = BasirahPrivacyGuard.redactSensitiveData(text);
    final apiKey = widget.basirahController.apiKeyForInput?.trim() ?? '';
    final leaksKey = apiKey.isNotEmpty && text.contains(apiKey);
    var outgoing = text;

    if (redaction.redactionsCount > 0 || leaksKey) {
      var preview = redaction.sanitizedText;
      if (leaksKey) preview = preview.replaceAll(apiKey, '[REDACTED_API_KEY]');
      final kinds = {
        ...redaction.redactedKinds,
        if (leaksKey) 'api_key',
      }.join(', ');
      final sendRedacted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.basirahRedactDialogTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.basirahRedactDialogBody(
                    redaction.redactionsCount + (leaksKey ? 1 : 0),
                    kinds,
                  ),
                  style: const TextStyle(height: 1.5),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: NexaryxPalette.of(ctx).stroke),
                  ),
                  child: Text(
                    preview,
                    style: const TextStyle(fontSize: 12.2, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.basirahSendRedactedBtn),
            ),
          ],
        ),
      );
      if (sendRedacted != true || !mounted) return;
      outgoing = preview;
    }

    if (preset == null) _inputController.clear();
    await widget.basirahController.sendMessage(outgoing);
    _scrollToBottom();
  }

  Future<void> _confirmExternalLink(String rawUrl) async {
    final s = widget.basirahController.appController.strings;
    if (!LinkLauncher.isSafeExternalUrl(rawUrl)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
      }
      return;
    }
    final host = LinkLauncher.hostLabel(rawUrl);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.basirahExternalLinkTitle),
        content: Text(
          s.basirahExternalLinkBody(host),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.basirahOpenLinkBtn),
          ),
        ],
      ),
    );
    if (ok == true) {
      final launched = await LinkLauncher.openExternal(rawUrl);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(s.openLinkFailed)));
      }
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahSettingsScreen(
          basirahController: widget.basirahController,
        ),
      ),
    );
  }

  void _showAboutDialog() {
    final c = widget.basirahController;
    final s = c.appController.strings;
    final p = NexaryxPalette.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            GradientMedallion(
              icon: Icons.auto_awesome_rounded,
              colors: p.brandGradient,
              size: 36,
              iconSize: 18,
              radius: 11,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(s.basirahAboutTitle)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(s.basirahAboutBody, style: const TextStyle(height: 1.55)),
              const SizedBox(height: 12),
              Text(
                '${s.basirahPromptVersionLabel}: v${BasirahSystemPrompt.version}',
                style: TextStyle(
                  color: p.sub,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (c.selectedModel != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${c.selectedModel!.displayName} (${c.selectedModel!.shortId})',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: p.sub, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearCurrent() async {
    final s = widget.basirahController.appController.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.basirahClearChat),
        content: Text(s.basirahClearChatConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.confirm),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.basirahController.clearCurrentConversation();
    }
  }

  void _showHistorySheet() {
    final c = widget.basirahController;
    final p = NexaryxPalette.of(context);
    final s = c.appController.strings;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => ListenableBuilder(
        listenable: c,
        builder: (_, __) {
          final convs = c.conversations;
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            maxChildSize: 0.9,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 14, 10),
                  child: Row(
                    children: [
                      Icon(Icons.history_rounded, color: p.gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.basirahHistoryTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (convs.isNotEmpty)
                        TextButton(
                          style: TextButton.styleFrom(foregroundColor: p.advanced),
                          onPressed: () async {
                            await c.clearAllConversations();
                          },
                          child: Text(s.basirahClearAllChats),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: convs.isEmpty
                      ? NexaryxEmptyState(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: s.basirahNoHistory,
                          imageAsset: CyberelleAssets.emptyNoRecentActivity,
                        )
                      : ListView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(10),
                          itemCount: convs.length,
                          itemBuilder: (_, idx) {
                            final conv = convs[idx];
                            final active = conv.id == c.activeConversationId;
                            return ListTile(
                              selected: active,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              leading: Icon(
                                Icons.chat_rounded,
                                color: active ? p.gold : p.sub,
                              ),
                              title: Text(
                                conv.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                _formatTimestamp(conv.updatedAt),
                                style: TextStyle(color: p.sub, fontSize: 11.5),
                              ),
                              trailing: IconButton(
                                onPressed: () => c.deleteConversation(conv.id),
                                icon: Icon(Icons.delete_outline_rounded, color: p.sub, size: 20),
                              ),
                              onTap: () {
                                c.selectConversation(conv.id);
                                Navigator.pop(ctx);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.basirahController;
    return ListenableBuilder(
      listenable: Listenable.merge([c, c.appController]),
      builder: (context, _) {
        final p = NexaryxPalette.of(context);
        final s = c.appController.strings;
        final msgs = c.currentMessages;

        if (msgs.length != _lastMsgCount) {
          _lastMsgCount = msgs.length;
          _scrollToBottom();
        }

        // Guard: never render a broken chat when unconfigured / unverified.
        if (!c.isReady) {
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !widget.embedded,
              title: Text(s.basirahTitle),
            ),
            body: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, 24, 24, widget.embedded ? 112 : 24),
                child: NexaryxCard(
                  padding: const EdgeInsets.all(24),
                  borderColor: p.stroke,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GradientMedallion(
                        icon: Icons.auto_awesome_rounded,
                        colors: p.brandGradient,
                        size: 64,
                        iconSize: 32,
                        radius: 20,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.basirahSetupPromptTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.basirahSetupPromptBody,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.sub, height: 1.55),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _openSettings,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: Text(s.basirahSetupCta),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _openAnalyzer(AnalysisType.link),
                            icon: const Icon(Icons.link_rounded, size: 16),
                            label: Text(
                              s.p4AnalyzeLinkTitle,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openScenarios,
                            icon: const Icon(Icons.school_outlined, size: 16),
                            label: Text(
                              s.p4ScenariosTitle,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            titleSpacing: widget.embedded ? 16 : 0,
            title: Row(
              children: [
                GradientMedallion(
                  icon: Icons.auto_awesome_rounded,
                  colors: p.brandGradient,
                  size: 36,
                  iconSize: 19,
                  radius: 12,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.basirahTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6.5,
                            height: 6.5,
                            decoration: BoxDecoration(
                              color: p.essential,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              c.selectedModel?.displayName ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.sub,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: s.basirahNewChat,
                onPressed: c.startNewConversation,
                icon: const Icon(Icons.add_comment_outlined, size: 20),
              ),
              IconButton(
                tooltip: s.basirahHistoryTitle,
                onPressed: _showHistorySheet,
                icon: const Icon(Icons.history_rounded, size: 21),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'clear':
                      _confirmClearCurrent();
                    case 'about':
                      _showAboutDialog();
                    case 'settings':
                      _openSettings();
                  }
                },
                itemBuilder: (_) => [
                  if (msgs.isNotEmpty)
                    PopupMenuItem(
                      value: 'clear',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_sweep_outlined, size: 19),
                          const SizedBox(width: 8),
                          Text(s.basirahClearChat),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'about',
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 19),
                        const SizedBox(width: 8),
                        Text(s.basirahAboutTitle),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'settings',
                    child: Row(
                      children: [
                        const Icon(Icons.tune_rounded, size: 19),
                        const SizedBox(width: 8),
                        Text(s.basirahSettingsTitle),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: msgs.isEmpty
                    ? _WelcomeView(
                        displayName: c.currentUserDisplayName,
                        onPickQuestion: _send,
                        basirahController: c,
                        onOpenAnalyzer: _openAnalyzer,
                        onOpenScenarios: _openScenarios,
                        onOpenHistory: _openHistory,
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                        itemCount: msgs.length + (c.isSending ? 1 : 0),
                        itemBuilder: (context, idx) {
                          if (idx == msgs.length) {
                            return _TypingBubble(label: s.basirahTyping);
                          }
                          final msg = msgs[idx];
                          final isLast = idx == msgs.length - 1;
                          return _MessageBubble(
                            message: msg,
                            timestamp: _formatTimestamp(msg.timestamp),
                            isLast: isLast,
                            isSending: c.isSending,
                            basirahController: c,
                            onCopy: () async {
                              await Clipboard.setData(ClipboardData(text: msg.text));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(content: Text(s.copied)));
                              }
                            },
                            onRegenerate: c.regenerateLastResponse,
                            onRetry: c.retryLastFailedMessage,
                            onExternalLinkTap: _confirmExternalLink,
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 12.5, color: p.sub),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        s.basirahChatDisclosure,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 10.6),
                      ),
                    ),
                  ],
                ),
              ),
              _ComposerBar(
                controller: _inputController,
                hint: s.basirahInputHint,
                isSending: c.isSending,
                bottomOffset: widget.embedded ? 86 : 0,
                onSend: () => _send(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({
    required this.displayName,
    required this.onPickQuestion,
    required this.basirahController,
    required this.onOpenAnalyzer,
    required this.onOpenScenarios,
    required this.onOpenHistory,
  });

  final String displayName;
  final ValueChanged<String> onPickQuestion;
  final BasirahController basirahController;
  final ValueChanged<AnalysisType> onOpenAnalyzer;
  final VoidCallback onOpenScenarios;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = basirahController.appController.strings;
    final questions = s.basirahSuggestedQuestions;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
      children: [
        Center(
          child: GradientMedallion(
            icon: Icons.auto_awesome_rounded,
            colors: p.brandGradient,
            size: 68,
            iconSize: 34,
            radius: 22,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          s.basirahPersonalizedGreeting(displayName),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: NexaryxTheme.displayFontOf(context),
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: p.text,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.basirahTagline,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.5),
        ),
        const SizedBox(height: 18),
        // Phase 4 Intelligence Center entry actions
        Text(
          s.p4HubTitle,
          style: TextStyle(
            fontFamily: NexaryxTheme.labelFontOf(context),
            color: p.gold,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        for (final entry in [
          (
            AnalysisType.message,
            Icons.sms_outlined,
            s.p4AnalyzeMessageTitle,
            s.p4AnalyzeMessageSubtitle,
            p.heroGradient,
          ),
          (
            AnalysisType.link,
            Icons.link_rounded,
            s.p4AnalyzeLinkTitle,
            s.p4AnalyzeLinkSubtitle,
            [p.info, p.goldDeep],
          ),
          (
            AnalysisType.situation,
            Icons.psychology_outlined,
            s.p4AnalyzeSituationTitle,
            s.p4AnalyzeSituationSubtitle,
            [p.goldDeep, p.gold],
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ScaleTap(
              onTap: () => onOpenAnalyzer(entry.$1),
              child: NexaryxCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    GradientMedallion(
                      icon: entry.$2,
                      colors: entry.$5,
                      size: 38,
                      iconSize: 19,
                      radius: 12,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.$4,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 11.4, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: Icon(Icons.image_outlined, size: 15, color: p.gold),
              label: Text(s.p4ScreenshotTitle, style: const TextStyle(fontSize: 11.5)),
              onPressed: () => onOpenAnalyzer(AnalysisType.screenshot),
            ),
            ActionChip(
              avatar: Icon(Icons.school_outlined, size: 15, color: p.gold),
              label: Text(s.p4ScenariosTitle, style: const TextStyle(fontSize: 11.5)),
              onPressed: onOpenScenarios,
            ),
            ActionChip(
              avatar: Icon(Icons.history_rounded, size: 15, color: p.gold),
              label: Text(s.p4HistoryTitle, style: const TextStyle(fontSize: 11.5)),
              onPressed: onOpenHistory,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          s.basirahSuggestedTitle,
          style: TextStyle(
            fontFamily: NexaryxTheme.labelFontOf(context),
            color: p.gold,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final q in questions)
              ActionChip(
                avatar: Icon(Icons.auto_awesome_outlined, size: 15, color: p.gold),
                label: Text(
                  q,
                  style: TextStyle(color: p.text, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                backgroundColor: p.panel,
                side: BorderSide(color: p.stroke),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onPressed: () => onPickQuestion(q),
              ),
          ],
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.timestamp,
    required this.isLast,
    required this.isSending,
    required this.basirahController,
    required this.onCopy,
    required this.onRegenerate,
    required this.onRetry,
    this.onExternalLinkTap,
  });

  final BasirahMessage message;
  final String timestamp;
  final bool isLast;
  final bool isSending;
  final BasirahController basirahController;
  final VoidCallback onCopy;
  final VoidCallback onRegenerate;
  final VoidCallback onRetry;
  final Future<void> Function(String url)? onExternalLinkTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = basirahController.appController.strings;
    final isUser = message.role == BasirahRole.user;

    if (message.isError) {
      final (label, icon, color) = basirahConnectionVisual(
        message.errorState ?? BasirahConnectionState.networkError,
        s,
        p,
      );
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: NexaryxCard(
          padding: const EdgeInsets.all(14),
          borderColor: color.withValues(alpha: 0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ],
              ),
              if (message.text.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  message.text,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: p.sub, fontSize: 11.5),
                ),
              ],
              if (isLast && !isSending) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: Text(s.basirahRetry),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.82,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.gold, p.goldDeep],
                ),
                borderRadius: const BorderRadiusDirectional.only(
                  topStart: Radius.circular(18),
                  topEnd: Radius.circular(18),
                  bottomEnd: Radius.circular(18),
                  bottomStart: Radius.circular(5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: CyberelleSurfaceTokens.of(context).onPrimary,
                      fontSize: 14.2,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timestamp,
                    style: TextStyle(
                      color: CyberelleSurfaceTokens.of(context).onPrimary.withValues(alpha: 0.78),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradientMedallion(
            icon: Icons.auto_awesome_rounded,
            colors: p.brandGradient,
            size: 32,
            iconSize: 16,
            radius: 11,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: NexaryxCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              borderColor: p.stroke,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NexaryxMarkdown(
                    data: message.text,
                    fontSize: 14,
                    onExternalLinkTap: onExternalLinkTap,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        timestamp,
                        style: TextStyle(color: p.sub, fontSize: 10.5),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: s.basirahCopyResponse,
                        onPressed: onCopy,
                        icon: Icon(Icons.copy_rounded, size: 16, color: p.sub),
                      ),
                      if (isLast && !isSending)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: s.basirahRegenerate,
                          onPressed: onRegenerate,
                          icon: Icon(Icons.refresh_rounded, size: 17, color: p.gold),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          GradientMedallion(
            icon: Icons.auto_awesome_rounded,
            colors: p.brandGradient,
            size: 32,
            iconSize: 16,
            radius: 11,
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.stroke),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: p.gold),
                ),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(color: p.sub, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.hint,
    required this.isSending,
    this.bottomOffset = 0,
    required this.onSend,
  });

  final TextEditingController controller;
  final String hint;
  final bool isSending;
  final double bottomOffset;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return SafeArea(
      top: false,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomOffset),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: p.panel,
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: hint,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 46,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                ),
                onPressed: isSending ? null : onSend,
                child: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
