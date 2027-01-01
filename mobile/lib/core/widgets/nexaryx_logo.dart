import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/nexaryx_colors.dart';
import '../theme/nexaryx_theme.dart';

/// Complete scalable vector logo suite for the feminine NEXARYX cybersecurity identity.
///
/// Combines:
/// - Modern rounded architectural shield
/// - Concentric digital fingerprint arcs
/// - Refined four-point sparkle crest
enum NexaryxLogoVariant {
  primary,
  secondary,
  standalone,
  monochrome,
  lightSurface,
  darkSurface,
  splash,
}

class NexaryxLogo extends StatelessWidget {
  const NexaryxLogo({
    super.key,
    this.size = 30,
    this.showWordmark,
    this.variant = NexaryxLogoVariant.primary,
    this.monochromeColor,
  });

  final double size;
  final bool? showWordmark;
  final NexaryxLogoVariant variant;
  final Color? monochromeColor;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final effectiveShowWordmark = showWordmark ??
        (variant != NexaryxLogoVariant.standalone &&
            variant != NexaryxLogoVariant.splash);

    final isDarkSurface = variant == NexaryxLogoVariant.darkSurface ||
        (variant != NexaryxLogoVariant.lightSurface && p.brightness == Brightness.dark);
    final wordmarkColor = switch (variant) {
      NexaryxLogoVariant.monochrome => monochromeColor ?? p.text,
      NexaryxLogoVariant.lightSurface => const Color(0xFF241A2D),
      NexaryxLogoVariant.darkSurface => const Color(0xFFFAF6FF),
      _ => p.text,
    };

    final mark = CustomPaint(
      size: Size(size, size),
      painter: _ShieldFingerprintPainter(
        gradientColors: p.brandGradient,
        monochrome: variant == NexaryxLogoVariant.monochrome,
        monochromeColor: monochromeColor ?? wordmarkColor,
        isDarkSurface: isDarkSurface,
        isSplash: variant == NexaryxLogoVariant.splash,
      ),
    );

    if (variant == NexaryxLogoVariant.secondary) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              'CYBERELLE',
              style: TextStyle(
                fontFamily: NexaryxTheme.englishFont,
                fontSize: size * 0.28,
                fontWeight: FontWeight.w800,
                letterSpacing: 3.0,
                color: wordmarkColor,
              ),
            ),
          ),
        ],
      );
    }

    if (!effectiveShowWordmark) return mark;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              'CYBERELLE',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.englishFont,
                fontSize: size * 0.54,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.9,
                color: wordmarkColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldFingerprintPainter extends CustomPainter {
  const _ShieldFingerprintPainter({
    required this.gradientColors,
    required this.monochrome,
    required this.monochromeColor,
    required this.isDarkSurface,
    required this.isSplash,
  });

  final List<Color> gradientColors;
  final bool monochrome;
  final Color monochromeColor;
  final bool isDarkSurface;
  final bool isSplash;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Optional luminous aura behind splash mark
    if (isSplash && !monochrome) {
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.5),
        w * 0.58,
        Paint()
          ..shader = RadialGradient(
            colors: [
              gradientColors[2].withValues(alpha: 0.34),
              gradientColors[3].withValues(alpha: 0.16),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.58)),
      );
    }

    final shader = monochrome
        ? null
        : LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: gradientColors,
          ).createShader(rect);

    // Sleek rounded cybersecurity shield
    final shield = Path()
      ..moveTo(w * 0.5, h * 0.08)
      ..cubicTo(w * 0.64, h * 0.14, w * 0.77, h * 0.16, w * 0.84, h * 0.18)
      ..quadraticBezierTo(w * 0.88, h * 0.19, w * 0.88, h * 0.24)
      ..cubicTo(w * 0.88, h * 0.56, w * 0.74, h * 0.78, w * 0.52, h * 0.91)
      ..quadraticBezierTo(w * 0.5, h * 0.925, w * 0.48, h * 0.91)
      ..cubicTo(w * 0.26, h * 0.78, w * 0.12, h * 0.56, w * 0.12, h * 0.24)
      ..quadraticBezierTo(w * 0.12, h * 0.19, w * 0.16, h * 0.18)
      ..cubicTo(w * 0.23, h * 0.16, w * 0.36, h * 0.14, w * 0.5, h * 0.08)
      ..close();

    // Filled surface
    final fillPaint = Paint()..style = PaintingStyle.fill;
    if (monochrome) {
      fillPaint.color = monochromeColor.withValues(alpha: 0.12);
    } else {
      fillPaint.shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          for (final c in gradientColors) c.withValues(alpha: isDarkSurface ? 0.24 : 0.14),
        ],
      ).createShader(rect);
    }
    canvas.drawPath(shield, fillPaint);

    // Crisp outer gradient border
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.072
      ..strokeJoin = StrokeJoin.round;
    if (monochrome) {
      strokePaint.color = monochromeColor;
    } else {
      strokePaint.shader = shader;
    }
    canvas.drawPath(shield, strokePaint);

    // Subtle digital fingerprint arcs inside shield core
    final fpPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.052
      ..strokeCap = StrokeCap.round;
    if (monochrome) {
      fpPaint.color = monochromeColor;
    } else {
      fpPaint.shader = shader;
    }

    final center = Offset(w * 0.5, h * 0.52);
    for (final (radius, start, sweep) in const [
      (0.21, math.pi * 0.92, math.pi * 1.18),
      (0.14, math.pi * 0.78, math.pi * 1.38),
      (0.07, math.pi * 0.65, math.pi * 1.65),
    ]) {
      final r = w * radius;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        start,
        sweep,
        false,
        fpPaint,
      );
    }

    // Center micro-dot for biometric balance
    final dotPaint = Paint()..style = PaintingStyle.fill;
    if (monochrome) {
      dotPaint.color = monochromeColor;
    } else {
      dotPaint.color = gradientColors[2];
    }
    canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.028, dotPaint);

    // Refined four-point sparkle star at top-right crest
    final sx = w * 0.84;
    final sy = h * 0.16;
    final sr = w * 0.12;
    final sparkle = Path()
      ..moveTo(sx, sy - sr)
      ..quadraticBezierTo(sx + sr * 0.15, sy - sr * 0.15, sx + sr, sy)
      ..quadraticBezierTo(sx + sr * 0.15, sy + sr * 0.15, sx, sy + sr)
      ..quadraticBezierTo(sx - sr * 0.15, sy + sr * 0.15, sx - sr, sy)
      ..quadraticBezierTo(sx - sr * 0.15, sy - sr * 0.15, sx, sy - sr)
      ..close();

    final sparklePaint = Paint()..style = PaintingStyle.fill;
    if (monochrome) {
      sparklePaint.color = monochromeColor;
    } else {
      sparklePaint.color = gradientColors[0];
    }
    canvas.drawPath(sparkle, sparklePaint);
  }

  @override
  bool shouldRepaint(covariant _ShieldFingerprintPainter oldDelegate) {
    if (oldDelegate.monochrome != monochrome ||
        oldDelegate.monochromeColor != monochromeColor ||
        oldDelegate.isDarkSurface != isDarkSurface ||
        oldDelegate.isSplash != isSplash ||
        oldDelegate.gradientColors.length != gradientColors.length) {
      return true;
    }
    for (var i = 0; i < gradientColors.length; i++) {
      if (oldDelegate.gradientColors[i] != gradientColors[i]) return true;
    }
    return false;
  }
}
