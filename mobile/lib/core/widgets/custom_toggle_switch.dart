import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/nexaryx_colors.dart';

/// Reusable pill-shaped animated toggle switch matching the NEXARYX
/// Instagram-inspired purple, pink, and violet visual identity.
class CustomToggleSwitch extends StatefulWidget {
  const CustomToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 50,
    this.height = 28,
    this.semanticLabel,
    this.haptic = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double width;
  final double height;
  final String? semanticLabel;
  final bool haptic;

  @override
  State<CustomToggleSwitch> createState() => _CustomToggleSwitchState();
}

class _CustomToggleSwitchState extends State<CustomToggleSwitch> {
  static const _activeGradient = [
    Color(0xFFD62976),
    Color(0xFF962FBF),
    Color(0xFF4F5BD5),
  ];

  bool _pressed = false;

  bool get _enabled => widget.onChanged != null;

  void _handleTap() {
    if (!_enabled) return;
    if (widget.haptic) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged!(!widget.value);
  }

  void _setPressed(bool next) {
    if (!_enabled || _pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reducedMotion ? Duration.zero : const Duration(milliseconds: 220);
    final pressDuration = reducedMotion ? Duration.zero : const Duration(milliseconds: 120);

    final thumbSize = (widget.height - 6).clamp(12.0, widget.height);
    final offTrack = isDark ? const Color(0xFF2E2244) : const Color(0xFFE7DDF5);
    final offBorder = isDark ? const Color(0xFF4B376B) : const Color(0xFFD4C5EC);

    final pill = AnimatedScale(
      scale: _pressed ? 0.92 : 1.0,
      duration: pressDuration,
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        width: widget.width,
        height: widget.height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.height / 2),
          gradient: widget.value
              ? const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: _activeGradient,
                )
              : null,
          color: widget.value ? null : offTrack,
          border: Border.all(
            color: widget.value ? Colors.transparent : offBorder,
            width: 1,
          ),
          boxShadow: widget.value && _enabled
              ? [
                  BoxShadow(
                    color: const Color(0xFFD62976).withValues(alpha: isDark ? 0.38 : 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : const [],
        ),
        child: AnimatedAlign(
          duration: animDuration,
          curve: Curves.easeOutCubic,
          alignment: widget.value
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Container(
            width: thumbSize,
            height: thumbSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.18),
                  blurRadius: 4,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      toggled: widget.value,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: _enabled ? _handleTap : null,
      child: Opacity(
        opacity: _enabled ? 1.0 : 0.42,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? _handleTap : null,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: widget.width,
              minHeight: 44,
            ),
            child: Center(
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: pill,
            ),
          ),
        ),
      ),
    );
  }
}
