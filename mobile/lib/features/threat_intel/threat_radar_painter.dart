import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import 'threat_intel_models.dart';

/// Lightweight awareness radar visualization driven strictly by actual
/// published alerts. Never simulates device scanning or fake threat counts.
class ThreatRadarVisualization extends StatefulWidget {
  const ThreatRadarVisualization({
    super.key,
    required this.categoryCounts,
    required this.maxSeverityFor,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.caption,
    this.labelForCategory,
    this.labelForSeverity,
  });

  final Map<ThreatCategory, int> categoryCounts;
  final ThreatSeverity? Function(ThreatCategory) maxSeverityFor;
  final ThreatCategory? selectedCategory;
  final ValueChanged<ThreatCategory> onSelectCategory;
  final String caption;
  final String Function(ThreatCategory)? labelForCategory;
  final String Function(ThreatSeverity)? labelForSeverity;

  @override
  State<ThreatRadarVisualization> createState() =>
      _ThreatRadarVisualizationState();
}

class _ThreatRadarVisualizationState extends State<ThreatRadarVisualization>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AmbientMotionScope.isEnabled(context)) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final activeCategories = ThreatCategory.values
        .where((c) => (widget.categoryCounts[c] ?? 0) > 0)
        .toList();

    return Column(
      children: [
        SizedBox(
          height: 204,
          width: double.infinity,
          child: Center(
            child: SizedBox(
              width: 204,
              height: 204,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final center = Offset(
                    constraints.maxWidth / 2,
                    constraints.maxHeight / 2,
                  );
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      ExcludeSemantics(
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (_, __) => CustomPaint(
                            size: const Size(204, 204),
                            painter: _RadarRingsPainter(
                              progress: _pulse.value,
                              primary: p.gold,
                              secondary: p.deepPurple,
                              stroke: p.stroke,
                            ),
                          ),
                        ),
                      ),
                      // Center shield emblem
                      ExcludeSemantics(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: p.heroGradient),
                            boxShadow: [
                              BoxShadow(
                                color: p.gold.withValues(alpha: 0.25),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.radar_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      // Real category markers mapped by actual severity ring
                      for (var i = 0; i < activeCategories.length; i++)
                        _buildMarker(
                          p: p,
                          center: center,
                          category: activeCategories[i],
                          index: i,
                          total: activeCategories.length,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.caption,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 11.4, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildMarker({
    required NexaryxPalette p,
    required Offset center,
    required ThreatCategory category,
    required int index,
    required int total,
  }) {
    final sev = widget.maxSeverityFor(category) ?? ThreatSeverity.informational;
    final count = widget.categoryCounts[category] ?? 0;
    final radiusFactor = switch (sev) {
      ThreatSeverity.critical || ThreatSeverity.high => 0.48,
      ThreatSeverity.moderate => 0.68,
      _ => 0.86,
    };
    final angle = (2 * math.pi * index / math.max(1, total)) - (math.pi / 2);
    final r = (center.dx - 16) * radiusFactor;
    final dx = center.dx + r * math.cos(angle);
    final dy = center.dy + r * math.sin(angle);
    final selected = widget.selectedCategory == category;
    final color = switch (sev) {
      ThreatSeverity.critical || ThreatSeverity.high => p.advanced,
      ThreatSeverity.moderate => p.optional,
      _ => p.info,
    };

    final catLabel = widget.labelForCategory?.call(category) ?? category.id;
    final sevLabel = widget.labelForSeverity?.call(sev) ?? sev.id;
    final semanticLabel = '$catLabel · $sevLabel ($count)';

    return Positioned(
      left: dx - 17,
      top: dy - 17,
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel,
        child: Tooltip(
          message: semanticLabel,
          child: GestureDetector(
            onTap: () => widget.onSelectCategory(category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? color : p.panel,
                border: Border.all(
                  color: color,
                  width: selected ? 2.4 : 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: selected ? 0.35 : 0.16),
                    blurRadius: selected ? 10 : 5,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  category.icon,
                  size: 16,
                  color: selected ? Colors.white : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarRingsPainter extends CustomPainter {
  _RadarRingsPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.stroke,
  });

  final double progress;
  final Color primary;
  final Color secondary;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (size.width / 2) - 8;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (final factor in const [0.36, 0.62, 0.86, 1.0]) {
      ringPaint.color = stroke.withValues(alpha: factor == 1.0 ? 0.55 : 0.36);
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    // Subtle cross axes
    final axisPaint = Paint()
      ..color = stroke.withValues(alpha: 0.25)
      ..strokeWidth = 0.9;
    canvas.drawLine(
      Offset(center.dx - maxR, center.dy),
      Offset(center.dx + maxR, center.dy),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR),
      Offset(center.dx, center.dy + maxR),
      axisPaint,
    );

    // Gentle expanding awareness ring (decorative only, no scanning beam claim)
    final pulseR = maxR * (0.25 + 0.75 * progress);
    final pulseAlpha = (1.0 - progress) * 0.22;
    final pulsePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = primary.withValues(alpha: pulseAlpha);
    canvas.drawCircle(center, pulseR, pulsePaint);
  }

  @override
  bool shouldRepaint(covariant _RadarRingsPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.stroke != stroke;
}
