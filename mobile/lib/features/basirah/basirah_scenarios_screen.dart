import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import 'basirah_analysis_models.dart';
import 'basirah_analysis_result_screen.dart';
import 'basirah_intelligence_controller.dart';
import 'basirah_scenario_catalog.dart';

/// Offline searchable catalog of 20 curated synthetic educational scenarios.
class BasirahScenariosScreen extends StatefulWidget {
  const BasirahScenariosScreen({
    super.key,
    required this.intelligenceController,
    this.onOpenSectionSlug,
    this.onOpenCyberSosId,
  });

  final BasirahIntelligenceController intelligenceController;
  final ValueChanged<String>? onOpenSectionSlug;
  final ValueChanged<String>? onOpenCyberSosId;

  @override
  State<BasirahScenariosScreen> createState() => _BasirahScenariosScreenState();
}

class _BasirahScenariosScreenState extends State<BasirahScenariosScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final appCtrl = widget.intelligenceController.basirahController.appController;
    final s = appCtrl.strings;
    final isAr = appCtrl.isAr;
    final items = BasirahScenarioCatalog.search(_query);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.p4ScenariosTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        itemCount: items.length + 1,
        itemBuilder: (context, idx) {
          if (idx == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: s.p4SearchScenariosHint,
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${s.p4OfflineExampleBadge} · ${BasirahScenarioCatalog.reviewDate}',
                    style: TextStyle(color: p.sub, fontSize: 11.5),
                  ),
                ],
              ),
            );
          }

          final sc = items[idx - 1];
          final riskColor = switch (sc.riskLevel) {
            AnalysisRiskLevel.critical || AnalysisRiskLevel.high => p.advanced,
            AnalysisRiskLevel.medium => p.optional,
            _ => p.essential,
          };

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ScaleTap(
              onTap: () {
                final report = sc.toReport(bundle: appCtrl.bundle, isAr: isAr);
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
              },
              child: NexaryxCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.school_outlined, color: p.gold, size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sc.title(isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: riskColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            s.p4RiskLabel(sc.riskLevel.name),
                            style: TextStyle(
                              color: riskColor,
                              fontSize: 10.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      sc.sampleText(isAr),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
