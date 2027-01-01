import 'package:flutter/material.dart';

import '../../core/security/screen_security_service.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'basirah_chat_screen.dart';
import 'basirah_controller.dart';
import 'basirah_status_helper.dart';

/// Dedicated configuration screen titled `إعدادات بصيرة AI`.
///
/// Manages user-provided Gemini API key storage via `flutter_secure_storage`,
/// real HTTPS connection verification, dynamic `generateContent` model
/// discovery & selection, card visibility, and honest security disclosures.
class BasirahSettingsScreen extends StatefulWidget {
  const BasirahSettingsScreen({
    super.key,
    required this.basirahController,
  });

  final BasirahController basirahController;

  @override
  State<BasirahSettingsScreen> createState() => _BasirahSettingsScreenState();
}

class _BasirahSettingsScreenState extends State<BasirahSettingsScreen> {
  late final TextEditingController _keyController = TextEditingController(
    text: widget.basirahController.apiKeyForInput ?? '',
  );
  bool _obscureKey = true;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final s = widget.basirahController.appController.strings;
    final ok = await widget.basirahController.saveApiKey(_keyController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(ok ? s.basirahKeySavedSnack : s.basirahStateEmptyKey),
        ),
      );
  }

  Future<void> _testConnection() async {
    FocusScope.of(context).unfocus();
    await widget.basirahController.testConnection(
      apiKeyOverride: _keyController.text,
    );
  }

  Future<void> _confirmRemoveKey() async {
    final s = widget.basirahController.appController.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.basirahRemoveKeyConfirmTitle),
        content: Text(s.basirahRemoveKeyConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.basirahRemoveKey),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.basirahController.removeApiKey();
    _keyController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s.basirahKeyRemovedSnack)));
  }

  void _openChat() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahChatScreen(
          basirahController: widget.basirahController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.basirahController;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final p = NexaryxPalette.of(context);
        final s = c.appController.strings;
        final (statusText, statusIcon, statusColor) =
            basirahConnectionVisual(c.connectionState, s, p);
        final isBusy = c.connectionState.isBusy;
        final models = c.discoveredModels;
        final selected = c.selectedModel;

        return ScreenSecurityScope(
          token: 'basirah_settings_screen',
          child: Scaffold(
          appBar: AppBar(title: Text(s.basirahSettingsTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              // Branded header + live connection status
              NexaryxCard(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: p.softGradient,
                ),
                borderColor: p.stroke,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GradientMedallion(
                          icon: Icons.auto_awesome_rounded,
                          colors: p.brandGradient,
                          size: 52,
                          iconSize: 26,
                          radius: 16,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.basirahTitle,
                                style: TextStyle(
                                  fontFamily: NexaryxTheme.displayFontOf(context),
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                ),
                              ),
                              Text(
                                s.basirahArabicIdentity,
                                style: TextStyle(
                                  color: p.deepPurple,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.basirahTagline,
                      style: TextStyle(color: p.sub, fontSize: 13, height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    // Connection status badge
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.panel.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (isBusy)
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: statusColor,
                              ),
                            )
                          else
                            Icon(statusIcon, color: statusColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  statusText,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                if (c.connectionState.isError &&
                                    c.lastErrorDetail != null &&
                                    c.lastErrorDetail!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    c.lastErrorDetail!,
                                    textDirection: TextDirection.ltr,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.sub,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // API Key Configuration Card
              NexaryxCard(
                padding: const EdgeInsets.all(16),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.basirahApiKeyLabel,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextField(
                        controller: _keyController,
                        obscureText: _obscureKey,
                        enableSuggestions: false,
                        autocorrect: false,
                        keyboardType: TextInputType.visiblePassword,
                        decoration: InputDecoration(
                          hintText: s.basirahApiKeyHint,
                          prefixIcon: Icon(Icons.key_rounded, color: p.gold),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_keyController.text.isNotEmpty)
                                IconButton(
                                  tooltip: s.clearSearch,
                                  onPressed: () {
                                    setState(() => _keyController.clear());
                                  },
                                  icon: Icon(Icons.close_rounded, color: p.sub, size: 19),
                                ),
                              IconButton(
                                onPressed: () =>
                                    setState(() => _obscureKey = !_obscureKey),
                                icon: Icon(
                                  _obscureKey
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: p.sub,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isBusy ? null : _saveKey,
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: Text(
                              s.basirahSaveKey,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: isBusy ? null : _testConnection,
                            icon: isBusy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.wifi_tethering_rounded, size: 18),
                            label: Text(
                              s.basirahTestConnection,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (c.hasApiKey) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: p.advanced),
                          onPressed: isBusy ? null : _confirmRemoveKey,
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          label: Text(s.basirahRemoveKey),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Dynamic Model Discovery & Selection Card
              NexaryxCard(
                padding: const EdgeInsets.all(16),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          s.basirahModelSelectionTitle,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        if (models.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.lavender.withValues(
                                alpha: p.brightness == Brightness.dark ? 0.5 : 0.85,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.basirahModelsCountBadge(models.length),
                              style: TextStyle(
                                color: p.deepPurple,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (models.isEmpty)
                      Text(
                        s.basirahModelSelectionHint,
                        style: TextStyle(color: p.sub, fontSize: 12.8, height: 1.5),
                      )
                    else ...[
                      DropdownButtonFormField<String>(
                        key: ValueKey('basirah-model-${selected?.name ?? "none"}'),
                        initialValue: selected != null &&
                                models.any((m) => m.name == selected.name)
                            ? selected.name
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.memory_rounded, color: p.gold),
                        ),
                        items: [
                          for (final m in models)
                            DropdownMenuItem<String>(
                              value: m.name,
                              child: Text(
                                '${m.displayName} (${m.shortId})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                        ],
                        onChanged: isBusy
                            ? null
                            : (nextName) {
                                if (nextName == null) return;
                                final model = models.firstWhere(
                                  (m) => m.name == nextName,
                                );
                                c.selectModel(model);
                              },
                      ),
                      const SizedBox(height: 10),
                      if (selected != null) ...[
                        Row(
                          children: [
                            Icon(
                              c.connectionVerified
                                  ? Icons.verified_rounded
                                  : Icons.info_outline_rounded,
                              size: 16,
                              color: c.connectionVerified ? p.essential : p.orange,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                c.connectionVerified
                                    ? s.basirahModelVerifiedLabel
                                    : s.basirahModelUnverifiedLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.connectionVerified ? p.essential : p.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (selected.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            selected.description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 12, height: 1.45),
                          ),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Home card visibility toggle
              Card(
                child: SwitchListTile(
                  secondary: GradientMedallion(
                    icon: Icons.dashboard_customize_outlined,
                    colors: p.brandGradient,
                    size: 38,
                    iconSize: 20,
                    radius: 12,
                  ),
                  title: Text(
                    s.basirahCardToggleTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    s.basirahCardToggleSubtitle,
                    style: TextStyle(color: p.sub, fontSize: 12),
                  ),
                  value: c.cardEnabled,
                  onChanged: c.setCardEnabled,
                ),
              ),
              const SizedBox(height: 12),

              // Encrypted local conversation retention control (Phase 00.1 — F-04)
              NexaryxCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                borderColor: p.stroke,
                child: Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    secondary: GradientMedallion(
                      icon: Icons.enhanced_encryption_outlined,
                      colors: [p.essential, p.info],
                      size: 36,
                      iconSize: 18,
                      radius: 12,
                    ),
                    title: Text(
                      s.basirahSaveConvsTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: Text(
                      s.basirahSaveConvsSubtitle,
                      style: TextStyle(color: p.sub, fontSize: 12),
                    ),
                    value: c.saveConversationsEnabled,
                    onChanged: c.setSaveConversationsEnabled,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Open chat CTA (active only after verified connection)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: c.isReady ? _openChat : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                  label: Text(
                    s.basirahOpenChat,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Honest API Key Security & Architecture Disclosure
              NexaryxCard(
                gradient: LinearGradient(colors: p.softGradient),
                borderColor: p.stroke,
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, color: p.deepPurple, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.basirahSecurityTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(color: p.deepPurple),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.basirahSecurityBody,
                            style: TextStyle(
                              color: p.sub,
                              fontSize: 12.2,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  s.basirahAttributionNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.sub, fontSize: 11.5),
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
