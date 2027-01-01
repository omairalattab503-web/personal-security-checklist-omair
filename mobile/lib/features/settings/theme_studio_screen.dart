import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/presentation/visual_presentation_models.dart';
import '../../core/presentation/visual_presentation_resolver.dart';
import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/cyberelle_theme_registry.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/custom_toggle_switch.dart';
import '../../core/widgets/design_system.dart';
import '../../core/widgets/nexaryx_logo.dart';
import '../../core/widgets/radial_progress.dart';
import '../../state/app_controller.dart';
import 'theme_studio.dart';

/// Full-screen **CYBERELLE Premium Theme Studio** showcasing all 20 curated
/// themes across 5 collections (**8 Light · 12 Dark**) with strictly isolated
/// live preview, explicit Apply & Revert, and Arabic/English Typography Studio.
///
/// Preview Isolation Guarantee:
/// - Selecting/browsing any theme card updates ONLY local `_previewThemeId`.
/// - Never mutates [ThemeController.themeId], never writes to SharedPreferences,
///   and never rebuilds `MaterialApp` until the user explicitly taps **Apply**.
/// - Tapping **Revert** or navigating back without applying restores the
///   active theme with zero side effects.
class ThemeStudioScreen extends StatefulWidget {
  const ThemeStudioScreen({
    super.key,
    required this.controller,
    this.initialCollection,
    this.initialPreviewThemeId,
  });

  final AppController controller;
  final ThemeCollection? initialCollection;
  final CyberelleThemeId? initialPreviewThemeId;

  @override
  State<ThemeStudioScreen> createState() => _ThemeStudioScreenState();
}

class _ThemeStudioScreenState extends State<ThemeStudioScreen> {
  late CyberelleThemeId _previewThemeId;
  ThemeCollection? _selectedCollection;
  Brightness? _selectedBrightness;

  ThemeController get _tc => widget.controller.themeController;

  @override
  void initState() {
    super.initState();
    _previewThemeId = widget.initialPreviewThemeId ?? _tc.themeId;
    _selectedCollection = widget.initialCollection;
  }

  bool get _hasPendingChange => _previewThemeId != _tc.themeId;

  List<CyberelleThemeDefinition> get _filteredThemes {
    return CyberelleThemeRegistry.all.where((def) {
      if (_selectedCollection != null && def.collection != _selectedCollection) {
        return false;
      }
      if (_selectedBrightness != null && def.brightness != _selectedBrightness) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> _applyPreview() async {
    if (!_hasPendingChange) return;
    HapticFeedback.mediumImpact();
    await _tc.setThemeId(_previewThemeId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(widget.controller.strings.themeAppliedSnack)));
  }

  void _revertPreview() {
    HapticFeedback.selectionClick();
    setState(() => _previewThemeId = _tc.themeId);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tc,
      builder: (context, _) {
        final s = widget.controller.strings;
        final p = NexaryxPalette.of(context);
        final previewDef = CyberelleThemeRegistry.byId(_previewThemeId);
        final previewThemeData = _tc.themeDataFor(_previewThemeId);
        final items = _filteredThemes;
        final ts = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.themeStudioFullTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    // 1. Isolated Live Preview Stage (never mutates MaterialApp)
                    Theme(
                      data: previewThemeData,
                      child: ThemePreviewStage(
                        definition: previewDef,
                        isActive: !_hasPendingChange,
                        isAr: _tc.isAr,
                        strings: s,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.themePreviewHint,
                      style: TextStyle(color: p.sub, fontSize: 12, height: 1.45),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.verified_outlined, size: 15, color: p.gold),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            s.themeOriginalLockNote,
                            style: TextStyle(
                              color: p.sub,
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 2. Collection filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterPill(
                            label: s.themeCollectionAll,
                            selected: _selectedCollection == null,
                            onTap: () => setState(() => _selectedCollection = null),
                          ),
                          for (final col in ThemeCollection.values) ...[
                            const SizedBox(width: 8),
                            _FilterPill(
                              label:
                                  '${s.themeCollectionName(col)} (${CyberelleThemeRegistry.byCollection(col).length})',
                              selected: _selectedCollection == col,
                              onTap: () => setState(() => _selectedCollection = col),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 3. Brightness filter chips (All 20 · Light 8 · Dark 12)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _BrightnessPill(
                            icon: Icons.auto_awesome_rounded,
                            label:
                                '${s.themeFilterAll} (${CyberelleThemeRegistry.all.length})',
                            selected: _selectedBrightness == null,
                            onTap: () => setState(() => _selectedBrightness = null),
                          ),
                          const SizedBox(width: 8),
                          _BrightnessPill(
                            icon: Icons.light_mode_rounded,
                            label:
                                '${s.themeFilterLight} (${CyberelleThemeRegistry.lightCount})',
                            selected: _selectedBrightness == Brightness.light,
                            onTap: () => setState(
                              () => _selectedBrightness = Brightness.light,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _BrightnessPill(
                            icon: Icons.dark_mode_rounded,
                            label:
                                '${s.themeFilterDark} (${CyberelleThemeRegistry.darkCount})',
                            selected: _selectedBrightness == Brightness.dark,
                            onTap: () => setState(
                              () => _selectedBrightness = Brightness.dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. Theme gallery grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: (152 * ts).roundToDouble(),
                      ),
                      itemBuilder: (_, index) {
                        final def = items[index];
                        return PremiumThemeCard(
                          definition: def,
                          isAr: _tc.isAr,
                          isPreviewing: _previewThemeId == def.id,
                          isActive: _tc.themeId == def.id,
                          collectionLabel: s.themeCollectionName(def.collection),
                          lightLabel: s.themeFilterLight,
                          darkLabel: s.themeFilterDark,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _previewThemeId = def.id);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // 5. Typography Studio
                    Row(
                      children: [
                        GradientMedallion(
                          icon: Icons.text_fields_rounded,
                          colors: [p.accentSecondary, p.info],
                          size: 36,
                          iconSize: 19,
                          radius: 11,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.fontStudioTitle,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                s.fontStudioSubtitle,
                                style: TextStyle(color: p.sub, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FontStyleGrid(controller: widget.controller),
                    const SizedBox(height: 8),
                    Text(
                      s.fontEnglishPairingNote,
                      style: TextStyle(color: p.sub, fontSize: 11.5, height: 1.45),
                    ),
                  ],
                ),
              ),

              // 6. Explicit Apply / Revert bottom action bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: p.panel,
                    border: Border(top: BorderSide(color: p.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('theme-studio-revert-btn'),
                          onPressed: _hasPendingChange ? _revertPreview : null,
                          icon: const Icon(Icons.undo_rounded, size: 18),
                          label: Text(
                            s.themeRevertBtn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          key: const ValueKey('theme-studio-apply-btn'),
                          onPressed: _hasPendingChange ? _applyPreview : null,
                          icon: Icon(
                            _hasPendingChange
                                ? Icons.check_rounded
                                : Icons.verified_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _hasPendingChange
                                ? s.themeApplyBtn
                                : s.themePreviewActiveBadge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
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

/// Realistic, self-contained CYBERELLE preview card rendered inside an isolated
/// `Theme(data: previewThemeData)` subtree.
class ThemePreviewStage extends StatelessWidget {
  const ThemePreviewStage({
    super.key,
    required this.definition,
    required this.isActive,
    required this.isAr,
    required this.strings,
  });

  final CyberelleThemeDefinition definition;
  final bool isActive;
  final bool isAr;
  final dynamic strings;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);

    return AnimatedContainer(
      key: ValueKey('preview-stage-${definition.id.name}'),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [t.screenBackdropStart, t.screenBackdropEnd],
        ),
        border: Border.all(color: p.stroke, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: t.shadowColor.withValues(alpha: definition.isDark ? 0.28 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Fixed official CYBERELLE logo + preview/active badge
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const NexaryxLogo(size: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.gold,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isActive
                        ? strings.themePreviewActiveBadge as String
                        : strings.themePreviewBadge as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: NexaryxTheme.labelFontOf(context),
                      color: t.onPrimary,
                      fontSize: 10.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Adaptive artwork strip matching the previewed theme's presentation family
          Builder(
            builder: (context) {
              final previewArt = VisualPresentationResolver.resolve(
                themeId: definition.id,
                placement: ArtworkPlacement.themeStudioPreview,
              );
              if (previewArt.family == ArtworkFamily.neutral) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 68,
                      width: double.infinity,
                      child: Image.asset(
                        previewArt.assetPath,
                        fit: BoxFit.cover,
                        alignment: previewArt.alignment,
                        cacheWidth: previewArt.cacheWidth,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // Mini inner pulse card with progress ring, name, toggle
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [t.cardAccentStart, t.cardAccentEnd],
              ),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                const RadialProgress(percent: 78, size: 52, strokeWidth: 5.5),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        definition.name(isAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          color: p.text,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        definition.tagline(isAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 11.2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                CustomToggleSwitch(
                  value: true,
                  onChanged: (_) {},
                  width: 42,
                  height: 24,
                  haptic: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Semantic status pills & input preview
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _StatusDotPill(
                color: p.essential,
                label: strings.themePreviewSafe as String,
              ),
              _StatusDotPill(
                color: p.optional,
                label: strings.themePreviewWarn as String,
              ),
              _StatusDotPill(
                color: p.advanced,
                label: strings.themePreviewRisk as String,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Simulated input & CTA row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 16, color: p.sub),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    strings.themePreviewSampleHint as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          NexaryxGradientButton(
            label: strings.themePreviewSampleCta as String,
            icon: Icons.auto_awesome_rounded,
            expanded: true,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _StatusDotPill extends StatelessWidget {
  const _StatusDotPill({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: p.text,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Visual theme card showing a multi-stop atmospheric preview, swatches,
/// brightness badge, active checkmark, and bilingual title/tagline.
class PremiumThemeCard extends StatelessWidget {
  const PremiumThemeCard({
    super.key,
    required this.definition,
    required this.isAr,
    required this.isPreviewing,
    required this.isActive,
    required this.collectionLabel,
    required this.lightLabel,
    required this.darkLabel,
    required this.onTap,
  });

  final CyberelleThemeDefinition definition;
  final bool isAr;
  final bool isPreviewing;
  final bool isActive;
  final String collectionLabel;
  final String lightLabel;
  final String darkLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = definition.palette;
    final t = definition.surfaceTokens;
    final highlighted = isPreviewing || isActive;

    return Semantics(
      button: true,
      selected: isPreviewing,
      label: '${definition.name(isAr)} — $collectionLabel',
      child: ScaleTap(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [t.screenBackdropStart, t.screenBackdropEnd],
            ),
            border: Border.all(
              color: isPreviewing
                  ? p.gold
                  : (isActive ? p.accentSecondary : p.line),
              width: isPreviewing ? 2.4 : (isActive ? 1.8 : 1.0),
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: p.glowA.withValues(alpha: definition.isDark ? 0.30 : 0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Swatch strip + active indicator
              Row(
                children: [
                  for (final sw in definition.previewSwatches) ...[
                    Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: sw,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  const Spacer(),
                  if (isActive)
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: p.gold,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: t.onPrimary,
                      ),
                    )
                  else if (isPreviewing)
                    Icon(Icons.visibility_rounded, size: 17, color: p.gold),
                ],
              ),
              const SizedBox(height: 8),

              // Mini card bar accent
              Container(
                height: 20,
                decoration: BoxDecoration(
                  color: p.panel,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.line),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: t.toggleActiveGradient,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      definition.isLight
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      size: 11,
                      color: p.gold,
                    ),
                  ],
                ),
              ),
              const Spacer(),

              Text(
                definition.name(isAr),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: NexaryxTheme.displayFontOf(context),
                  color: p.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                definition.tagline(isAr),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.sub, fontSize: 10.6),
              ),
              const SizedBox(height: 4),
              Text(
                '${definition.isLight ? lightLabel : darkLabel} · $collectionLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.gold,
                  fontSize: 9.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? p.gold : p.panel,
          border: Border.all(color: selected ? p.gold : p.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: NexaryxTheme.labelFontOf(context),
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? t.onPrimary : p.text,
          ),
        ),
      ),
    );
  }
}

class _BrightnessPill extends StatelessWidget {
  const _BrightnessPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? p.tint : p.surface,
          border: Border.all(color: selected ? p.gold : p.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: selected ? p.gold : p.sub),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: NexaryxTheme.labelFontOf(context),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected ? p.gold : p.sub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
