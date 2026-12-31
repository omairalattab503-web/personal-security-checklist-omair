import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/nexaryx_colors.dart';

/// Allows disabling infinite ambient loops for accessibility or widget tests.
class AmbientMotionScope extends InheritedWidget {
  const AmbientMotionScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  static bool isEnabled(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AmbientMotionScope>();
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return (scope?.enabled ?? true) && !reduced;
  }

  @override
  bool updateShouldNotify(covariant AmbientMotionScope oldWidget) {
    return oldWidget.enabled != enabled;
  }
}

/// Soft animated drifting radial aurora glow orbs behind hero headers.
class AuroraBackdrop extends StatefulWidget {
  const AuroraBackdrop({
    super.key,
    required this.child,
    this.borderRadius = 24,
  });

  final Widget child;
  final double borderRadius;

  @override
  State<AuroraBackdrop> createState() => _AuroraBackdropState();
}

class _AuroraBackdropState extends State<AuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  bool _looping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate = AmbientMotionScope.isEnabled(context);
    if (shouldAnimate && !_looping) {
      _looping = true;
      _controller.repeat(reverse: true);
    } else if (!shouldAnimate && _looping) {
      _looping = false;
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AuroraPainter(
                    phase: _controller.value,
                    baseColor: p.panel,
                    tintColor: p.tint,
                    glowA: p.glowA,
                    glowB: p.glowB,
                  ),
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({
    required this.phase,
    required this.baseColor,
    required this.tintColor,
    required this.glowA,
    required this.glowB,
  });

  final double phase;
  final Color baseColor;
  final Color tintColor;
  final Color glowA;
  final Color glowB;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [baseColor, tintColor],
        ).createShader(rect),
    );

    final angle = phase * math.pi;
    final c1 = Offset(
      size.width * (0.2 + 0.14 * math.sin(angle)),
      size.height * (0.18 + 0.12 * math.cos(angle)),
    );
    final c2 = Offset(
      size.width * (0.84 - 0.15 * math.cos(angle)),
      size.height * (0.82 - 0.14 * math.sin(angle)),
    );
    final r1 = size.shortestSide * 0.92;
    final r2 = size.shortestSide * 0.85;

    canvas.drawCircle(
      c1,
      r1,
      Paint()
        ..shader = RadialGradient(
          colors: [glowA.withValues(alpha: 0.28), glowA.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c1, radius: r1)),
    );
    canvas.drawCircle(
      c2,
      r2,
      Paint()
        ..shader = RadialGradient(
          colors: [glowB.withValues(alpha: 0.24), glowB.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c2, radius: r2)),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.glowA != glowA ||
        oldDelegate.glowB != glowB ||
        oldDelegate.baseColor != baseColor;
  }
}

/// Tactile bouncy scale feedback on press.
class ScaleTap extends StatefulWidget {
  const ScaleTap({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.965,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<ScaleTap> createState() => _ScaleTapState();
}

class _ScaleTapState extends State<ScaleTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              _setPressed(false);
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Smooth finite staggered fade + slide entrance for cards and lists.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.offsetY = 18,
  });

  final int index;
  final Widget child;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    if (!AmbientMotionScope.isEnabled(context)) return child;
    final delayMs = math.min(index * 45, 360);
    final totalMs = 340 + delayMs;
    final start = delayMs / totalMs;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Duotone gradient icon medallion for sections, articles, and badges.
class GradientMedallion extends StatelessWidget {
  const GradientMedallion({
    super.key,
    required this.icon,
    required this.colors,
    this.size = 42,
    this.iconSize = 20,
    this.radius = 13,
  });

  final IconData icon;
  final List<Color> colors;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c1 = colors.first;
    final c2 = colors.length > 1 ? colors[1] : c1;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ),
        boxShadow: [
          BoxShadow(
            color: c1.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: iconSize),
    );
  }
}

/// Controller for triggering celebratory particle bursts.
class ConfettiController extends ChangeNotifier {
  int _burstCount = 0;
  int get burstCount => _burstCount;

  void burst() {
    _burstCount++;
    notifyListeners();
  }
}

/// Lightweight celebratory confetti particle burst overlay.
class ConfettiBurstOverlay extends StatefulWidget {
  const ConfettiBurstOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  final ConfettiController controller;
  final Widget child;

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  List<_Particle> _particles = const [];
  final math.Random _rng = math.Random();
  int _lastBurst = 0;

  @override
  void initState() {
    super.initState();
    _lastBurst = widget.controller.burstCount;
    widget.controller.addListener(_onBurst);
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onBurst);
      _lastBurst = widget.controller.burstCount;
      widget.controller.addListener(_onBurst);
    }
  }

  void _onBurst() {
    if (!mounted || widget.controller.burstCount == _lastBurst) return;
    _lastBurst = widget.controller.burstCount;
    if (!AmbientMotionScope.isEnabled(context)) return;

    final p = NexaryxPalette.of(context);
    final colors = [
      p.gold,
      p.goldBright,
      p.accentSecondary,
      p.essential,
      p.info,
      p.rose,
    ];
    _particles = List.generate(34, (i) {
      final angle = -math.pi / 2 + (_rng.nextDouble() - 0.5) * 1.9;
      final speed = 170 + _rng.nextDouble() * 240;
      return _Particle(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        size: 5 + _rng.nextDouble() * 5.5,
        rotation: _rng.nextDouble() * math.pi * 2,
        rotSpeed: (_rng.nextDouble() - 0.5) * 10,
        color: colors[i % colors.length],
        isCircle: i % 3 == 0,
      );
    });
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onBurst);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                if (!_anim.isAnimating && _anim.value == 0) {
                  return const SizedBox.shrink();
                }
                if (_anim.isCompleted) return const SizedBox.shrink();
                return CustomPaint(
                  painter: _ConfettiPainter(
                    progress: _anim.value,
                    particles: _particles,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Particle {
  const _Particle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotation,
    required this.rotSpeed,
    required this.color,
    required this.isCircle,
  });

  final double vx;
  final double vy;
  final double size;
  final double rotation;
  final double rotSpeed;
  final Color color;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.particles});

  final double progress;
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.42);
    final t = progress * 1.1;
    final fade = (1 - progress).clamp(0.0, 1.0);
    const gravity = 460.0;

    for (final pt in particles) {
      final dx = origin.dx + pt.vx * t;
      final dy = origin.dy + pt.vy * t + 0.5 * gravity * t * t;
      final paint = Paint()..color = pt.color.withValues(alpha: fade);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(pt.rotation + pt.rotSpeed * t);
      if (pt.isCircle) {
        canvas.drawCircle(Offset.zero, pt.size * 0.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: pt.size * 1.35, height: pt.size * 0.6),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Smooth fade + subtle directional slide route transition.
class FadeSlideRoute<T> extends PageRouteBuilder<T> {
  FadeSlideRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final isRtl = Directionality.of(context) == TextDirection.rtl;
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final beginOffset = Offset(isRtl ? -0.06 : 0.06, 0.015);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(begin: beginOffset, end: Offset.zero).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// Springy bookmark toggle icon with micro-interaction bounce (180ms).
class BookmarkBounceButton extends StatefulWidget {
  const BookmarkBounceButton({
    super.key,
    required this.saved,
    required this.onToggle,
    this.tooltip,
    this.size = 22,
  });

  final bool saved;
  final VoidCallback onToggle;
  final String? tooltip;
  final double size;

  @override
  State<BookmarkBounceButton> createState() => _BookmarkBounceButtonState();
}

class _BookmarkBounceButtonState extends State<BookmarkBounceButton> {
  bool _popping = false;

  void _handleTap() {
    HapticFeedback.selectionClick();
    setState(() => _popping = true);
    widget.onToggle();
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _popping = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: _handleTap,
      icon: AnimatedScale(
        scale: _popping ? 1.28 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Icon(
          widget.saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: widget.size,
          color: widget.saved ? p.gold : p.sub,
        ),
      ),
    );
  }
}
