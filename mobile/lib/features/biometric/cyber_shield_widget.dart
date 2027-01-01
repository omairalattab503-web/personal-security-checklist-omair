import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/nexaryx_logo.dart';
import 'biometric_auth_controller.dart';

/// Futuristic circular Instagram-gradient shield centerpiece for Cyber Guardian.
class CyberShieldWidget extends StatefulWidget {
  const CyberShieldWidget({
    super.key,
    required this.state,
    this.size = 196,
  });

  final BiometricAuthState state;
  final double size;

  @override
  State<CyberShieldWidget> createState() => _CyberShieldWidgetState();
}

class _CyberShieldWidgetState extends State<CyberShieldWidget>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool _animating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant CyberShieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _syncAnimations();
  }

  void _syncAnimations() {
    final enabled = AmbientMotionScope.isEnabled(context);
    if (!enabled) {
      _animating = false;
      _spin.stop();
      _pulse.stop();
      return;
    }
    if (!_animating) {
      _animating = true;
      _pulse.repeat(reverse: true);
    }
    if (widget.state == BiometricAuthState.scanning) {
      if (!_spin.isAnimating) _spin.repeat();
    } else {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final isDark = p.brightness == Brightness.dark;
    final isSuccess = widget.state == BiometricAuthState.success;
    final isError = widget.state == BiometricAuthState.failed ||
        widget.state == BiometricAuthState.lockedOut ||
        widget.state == BiometricAuthState.permanentlyLockedOut;
    final isScanning = widget.state == BiometricAuthState.scanning;

    final ringColors = isSuccess
        ? [p.essential, Color.lerp(p.essential, Colors.white, 0.25) ?? p.essential, Color.lerp(p.essential, Colors.white, 0.45) ?? p.essential]
        : isError
            ? [p.advanced, Color.lerp(p.advanced, Colors.white, 0.2) ?? p.advanced, p.optional]
            : t.shieldOuterGradient;

    final glowColor = isSuccess
        ? p.essential
        : isError
            ? p.advanced
            : p.gold;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_spin, _pulse]),
        builder: (context, _) {
          final pulseScale = _animating ? 0.96 + (_pulse.value * 0.08) : 1.0;
          final glowAlpha = isScanning
              ? 0.34
              : (_animating ? 0.16 + (_pulse.value * 0.12) : 0.2);

          return Stack(
            alignment: Alignment.center,
            children: [
              // Subtle ambient glowing aura
              Transform.scale(
                scale: pulseScale,
                child: Container(
                  width: widget.size * 0.92,
                  height: widget.size * 0.92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        glowColor.withValues(alpha: glowAlpha),
                        p.accentSecondary.withValues(alpha: glowAlpha * 0.45),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Rotating scan ring (active during native biometric prompt)
              Transform.rotate(
                angle: _spin.value * 2 * math.pi,
                child: CustomPaint(
                  size: Size.square(widget.size * 0.88),
                  painter: _GradientRingPainter(
                    colors: ringColors,
                    strokeWidth: isScanning ? 4.2 : 2.6,
                    sweepFraction: isScanning ? 0.72 : 1.0,
                  ),
                ),
              ),

              // Inner glassmorphic shield medallion
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: widget.size * 0.66,
                height: widget.size * 0.66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [t.shieldMedallionStart, t.shieldMedallionEnd],
                  ),
                  border: Border.all(
                    color: glowColor.withValues(alpha: isSuccess ? 0.72 : 0.35),
                    width: 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: glowColor.withValues(alpha: isDark ? 0.28 : 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: isSuccess
                        ? Icon(
                            Icons.verified_user_rounded,
                            key: const ValueKey('ok'),
                            size: widget.size * 0.30,
                            color: p.essential,
                          )
                        : NexaryxLogo(
                            key: const ValueKey('logo'),
                            size: widget.size * 0.34,
                            variant: NexaryxLogoVariant.standalone,
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GradientRingPainter extends CustomPainter {
  const _GradientRingPainter({
    required this.colors,
    required this.strokeWidth,
    required this.sweepFraction,
  });

  final List<Color> colors;
  final double strokeWidth;
  final double sweepFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = SweepGradient(colors: colors).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    canvas.drawArc(
      Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
      -math.pi / 2,
      2 * math.pi * sweepFraction,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _GradientRingPainter oldDelegate) {
    return oldDelegate.sweepFraction != sweepFraction ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.colors != colors;
  }
}
