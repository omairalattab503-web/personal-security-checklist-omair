import 'package:flutter/material.dart';

import '../../core/assets/cyberelle_assets.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'basirah_analysis_result_screen.dart';
import 'basirah_intelligence_controller.dart';

/// Privacy-first opt-in history of structured analysis summaries (OFF by default).
class BasirahAnalysisHistoryScreen extends StatelessWidget {
  const BasirahAnalysisHistoryScreen({
    super.key,
    required this.intelligenceController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
  });

  final BasirahIntelligenceController intelligenceController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final ic = intelligenceController;

    return ListenableBuilder(
      listenable: Listenable.merge([ic, ic.basirahController.appController]),
      builder: (context, _) {
        final s = ic.basirahController.appController.strings;
        final entries = ic.history;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.p4HistoryTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (entries.isNotEmpty)
                IconButton(
                  tooltip: s.p4HistoryClearAll,
                  onPressed: ic.clearHistory,
                  icon: Icon(Icons.delete_sweep_outlined, color: p.advanced),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              NexaryxCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                borderColor: p.stroke,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: ic.saveHistoryEnabled,
                        onChanged: ic.setSaveHistoryEnabled,
                        title: Text(
                          s.p4HistoryOptInLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      s.p4HistoryPrivacyNote,
                      style: TextStyle(color: p.sub, fontSize: 11.8, height: 1.45),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (entries.isEmpty)
                NexaryxEmptyState(
                  icon: Icons.history_toggle_off_rounded,
                  title: s.p4HistoryEmpty,
                  imageAsset: CyberelleAssets.emptyNoRecentActivity,
                )
              else
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: NexaryxCard(
                      padding: EdgeInsets.zero,
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          title: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            s.p4VerdictLabel(entry.report.verdict.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 12),
                          ),
                          trailing: IconButton(
                            onPressed: () => ic.deleteHistoryEntry(entry.id),
                            icon: Icon(Icons.delete_outline_rounded,
                                color: p.sub, size: 20),
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              FadeSlideRoute<void>(
                                builder: (_) => BasirahAnalysisResultScreen(
                                  report: entry.report,
                                  strings: s,
                                  onOpenSectionSlug: onOpenSectionSlug,
                                  onOpenCyberSosId: onOpenCyberSosId,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
