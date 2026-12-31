import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/nexaryx_colors.dart';

/// Smoothly animated circular gold progress gauge.
class RadialProgress extends StatelessWidget {
  const RadialProgress({
    super.key,
    required this.percent,
    this.size = 84,
    this.strokeWidth = 7,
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
      duration: const Duration(milliseconds: 520),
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
              strokeWidth: strokeWidth,
            ),
            child: Center(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${(value * 100).round()}%',
                  style: TextStyle(
                    fontSize: size * 0.23,
                    fontWeight: FontWeight.w800,
                    color: p.gold,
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
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color progressHighlight;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final sweep = progress * 2 * math.pi;
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [progressColor, progressHighlight, progressColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RadialPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
