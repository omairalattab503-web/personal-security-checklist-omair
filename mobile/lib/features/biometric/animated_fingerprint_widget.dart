import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/widgets/animated_ui.dart';
import 'biometric_auth_controller.dart';

/// Interactive animated fingerprint (or Face ID) trigger button.
class AnimatedFingerprintWidget extends StatefulWidget {
  const AnimatedFingerprintWidget({
    super.key,
    required this.state,
    required this.kind,
    required this.label,
    required this.onTap,
    this.size = 86,
  });

  final BiometricAuthState state;
  final BiometricKind kind;
  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  State<AnimatedFingerprintWidget> createState() => _AnimatedFingerprintWidgetState();
}

class _AnimatedFingerprintWidgetState extends State<AnimatedFingerprintWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncScan();
  }

  @override
  void didUpdateWidget(covariant AnimatedFingerprintWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _syncScan();
  }

  void _syncScan() {
    final enabled = AmbientMotionScope.isEnabled(context);
    if (enabled && widget.state == BiometricAuthState.scanning) {
      if (!_scan.isAnimating) _scan.repeat(reverse: true);
    } else {
      _scan.stop();
      _scan.value = 0.0;
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final scanning = widget.state == BiometricAuthState.scanning;
    final failed = widget.state == BiometricAuthState.failed;
    final iconData = widget.kind == BiometricKind.face
        ? Icons.face_retouching_natural_rounded
        : Icons.fingerprint_rounded;

    final borderColors = failed
        ? [p.advanced, p.optional]
        : t.shieldOuterGradient;

    return Semantics(
      button: true,
      enabled: widget.onTap != null && !scanning,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
        onTapUp: widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: widget.onTap != null ? () => setState(() => _pressed = false) : null,
        onTap: widget.onTap == null || scanning
            ? null
            : () {
                HapticFeedback.mediumImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _pressed ? 0.92 : (scanning ? 1.05 : 1.0),
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: Container(
            width: widget.size,
            height: widget.size,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: borderColors,
              ),
              boxShadow: [
                BoxShadow(
                  color: (failed ? p.advanced : p.gold).withValues(alpha: scanning ? 0.42 : 0.24),
                  blurRadius: scanning ? 22 : 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: Container(
                color: p.panel,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      iconData,
                      size: widget.size * 0.54,
                      color: failed ? p.advanced : p.gold,
                    ),
                    if (scanning)
                      AnimatedBuilder(
                        animation: _scan,
                        builder: (context, _) {
                          final y = (_scan.value - 0.5) * widget.size * 0.65;
                          return Transform.translate(
                            offset: Offset(0, y),
                            child: Container(
                              width: widget.size * 0.72,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(colors: t.shieldOuterGradient),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.gold.withValues(alpha: 0.7),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
