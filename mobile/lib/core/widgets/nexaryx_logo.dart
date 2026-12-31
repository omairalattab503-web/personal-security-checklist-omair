import 'package:flutter/material.dart';

import '../theme/nexaryx_colors.dart';

/// Geometric NEXARYX shield mark + optional dual-tone wordmark.
class NexaryxLogo extends StatelessWidget {
  const NexaryxLogo({super.key, this.size = 28, this.showWordmark = true});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(size, size * 0.88),
            painter: _NexaryxMarkPainter(p.gold, p.goldBright, p.accentSecondary),
          ),
          if (showWordmark) ...[
            const SizedBox(width: 9),
            Text(
              'NEXARYX',
              style: TextStyle(
                fontSize: size * 0.62,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
                color: p.text,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NexaryxMarkPainter extends CustomPainter {
  const _NexaryxMarkPainter(this.gold, this.goldBright, this.accentSecondary);

  final Color gold;
  final Color goldBright;
  final Color accentSecondary;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shield = Path()
      ..moveTo(w * 0.5, h * 0.04)
      ..lineTo(w * 0.94, h * 0.22)
      ..lineTo(w * 0.84, h * 0.72)
      ..lineTo(w * 0.5, h * 0.96)
      ..lineTo(w * 0.16, h * 0.72)
      ..lineTo(w * 0.06, h * 0.22)
      ..close();

    final strokePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [goldBright, gold, accentSecondary],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [gold.withValues(alpha: 0.2), accentSecondary.withValues(alpha: 0.08)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(shield, fillPaint);
    canvas.drawPath(shield, strokePaint);

    final inner = Path()
      ..moveTo(w * 0.34, h * 0.66)
      ..lineTo(w * 0.34, h * 0.34)
      ..lineTo(w * 0.66, h * 0.66)
      ..lineTo(w * 0.66, h * 0.34);

    final innerPaint = Paint()
      ..color = goldBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(inner, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _NexaryxMarkPainter oldDelegate) {
    return oldDelegate.gold != gold ||
        oldDelegate.goldBright != goldBright ||
        oldDelegate.accentSecondary != accentSecondary;
  }
}
