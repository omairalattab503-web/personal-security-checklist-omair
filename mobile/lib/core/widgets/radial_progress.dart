import 'dart:math' as math;

import 'package:flutter/material.dart';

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
    final clamped = percent.clamp(0, 100);
    return TweenAnimationBuilder<double>(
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
              progressColor: p.gold,
              progressHighlight: p.goldBright,
              accentSecondary: p.accentSecondary,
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
    );
  }
}

class _RadialPainter extends CustomPainter {
  const _RadialPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.progressHighlight,
    required this.accentSecondary,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color progressHighlight;
  final Color accentSecondary;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth - 6) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle halo glow behind gauge
    if (progress > 0.01) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              progressColor.withValues(alpha: 0.16),
              progressColor.withValues(alpha: 0),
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
        colors: [progressColor, accentSecondary, progressHighlight, progressColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);

    // Glowing dot marker at the arc tip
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
      Paint()..color = progressHighlight,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.accentSecondary != accentSecondary;
  }
}
