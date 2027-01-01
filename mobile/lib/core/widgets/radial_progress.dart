import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/cyberelle_theme_models.dart';
import '../theme/nexaryx_colors.dart';
import '../theme/nexaryx_theme.dart';

/// Smoothly animated circular gradient progress gauge with luminous tip dot.
class RadialProgress extends StatelessWidget {
  const RadialProgress({
    super.key,
    required this.percent,
    this.size = 86,
    this.strokeWidth = 7.5,
  });

  final int percent;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final clamped = percent.clamp(0, 100);
    return Semantics(
      label: '$clamped%',
      value: '$clamped%',
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped / 100.0),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _RadialPainter(
                  progress: value,
                  trackColor: p.track,
                  gradientColors: t.shieldOuterGradient,
                  progressHighlight: p.gold,
                  strokeWidth: strokeWidth,
                ),
                child: Center(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${(value * 100).round()}%',
                      style: TextStyle(
                        fontFamily: NexaryxTheme.displayFontOf(context),
                        fontSize: size * 0.22,
                        fontWeight: FontWeight.w800,
                        color: p.gold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RadialPainter extends CustomPainter {
  const _RadialPainter({
    required this.progress,
    required this.trackColor,
    required this.gradientColors,
    required this.progressHighlight,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final List<Color> gradientColors;
  final Color progressHighlight;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth - 6) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (progress > 0.01) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              progressHighlight.withValues(alpha: 0.14),
              progressHighlight.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius + 12)),
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0) return;

    final sweep = progress * 2 * math.pi;
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [...gradientColors, gradientColors.first],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);

    final tipAngle = -math.pi / 2 + sweep;
    final tip = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    canvas.drawCircle(
      tip,
      strokeWidth * 0.9,
      Paint()..color = progressHighlight.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      tip,
      strokeWidth * 0.48,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialPainter oldDelegate) {
    if (oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressHighlight != progressHighlight ||
        oldDelegate.gradientColors.length != gradientColors.length) {
      return true;
    }
    for (var i = 0; i < gradientColors.length; i++) {
      if (oldDelegate.gradientColors[i] != gradientColors[i]) return true;
    }
    return false;
  }
}
