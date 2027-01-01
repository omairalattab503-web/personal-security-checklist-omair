import 'package:flutter/material.dart';

import '../theme/cyberelle_theme_models.dart';
import '../theme/nexaryx_colors.dart';
import '../theme/nexaryx_theme.dart';
import 'animated_ui.dart';
import 'cyberelle_art.dart';

/// Unified premium gradient primary button supporting loading, disabled, and success states.
class NexaryxGradientButton extends StatelessWidget {
  const NexaryxGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.success = false,
    this.expanded = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool success;
  final bool expanded;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final t = CyberelleSurfaceTokens.of(context);
    final disabled = onPressed == null || loading;
    final colors = success
        ? [p.essential, p.essential]
        : disabled
            ? [p.track, p.track]
            : [p.goldBright, p.gold, p.goldDeep];
    final fg = success
        ? t.onSuccess
        : disabled
            ? p.sub
            : ThemeContrast.bestOnColor(p.gold, light: Colors.white, dark: t.onPrimary);

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: disabled
            ? const []
            : [
                BoxShadow(
                  color: colors[1].withValues(alpha: 0.34),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loading) ...[
            SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: fg,
              ),
            ),
            const SizedBox(width: 8),
          ] else if (success) ...[
            Icon(Icons.check_rounded, size: 19, color: fg),
            const SizedBox(width: 7),
          ] else if (icon != null) ...[
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 7),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.labelFontOf(context),
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );

    final Widget interactive = disabled
        ? content
        : ScaleTap(
            onTap: onPressed,
            scale: 0.96,
            child: content,
          );
    return Semantics(
      button: true,
      enabled: !disabled,
      label: label,
      child: interactive,
    );
  }
}

/// Elegant secondary outlined/tinted button matching the brand identity.
class NexaryxSecondaryButton extends StatelessWidget {
  const NexaryxSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final disabled = onPressed == null;
    final inner = ScaleTap(
      onTap: onPressed,
      scale: 0.965,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: p.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.stroke),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: p.gold),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: NexaryxTheme.labelFontOf(context),
                  color: p.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: !disabled,
      label: label,
      child: inner,
    );
  }
}

/// Consistent soft-shadowed rounded card matching the Instagram-inspired identity.
class NexaryxCard extends StatelessWidget {
  const NexaryxCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.borderColor,
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? p.panel : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? p.line),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: p.deepPurple.withValues(alpha: 0.045),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: child,
    );
  }
}

/// Welcoming empty state with gradient medallion & optional action CTA.
class NexaryxEmptyState extends StatelessWidget {
  const NexaryxEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.imageAsset,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageAsset != null)
              CyberelleEmptyArt(
                assetPath: imageAsset!,
                fallbackIcon: icon,
                size: 86,
              )
            else
              GradientMedallion(
                icon: icon,
                colors: [p.gold, p.accentSecondary],
                size: 62,
                iconSize: 30,
                radius: 20,
              ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.sub, fontSize: 13.5),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              NexaryxSecondaryButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Subtle animated loading skeleton block.
class NexaryxSkeleton extends StatefulWidget {
  const NexaryxSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 18,
    this.radius = 12,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<NexaryxSkeleton> createState() => _NexaryxSkeletonState();
}

class _NexaryxSkeletonState extends State<NexaryxSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = AmbientMotionScope.isEnabled(context);
    if (enabled && !_running) {
      _running = true;
      _anim.repeat(reverse: true);
    } else if (!enabled && _running) {
      _running = false;
      _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          color: Color.lerp(
            p.track.withValues(alpha: 0.6),
            p.lavender.withValues(alpha: 0.85),
            _anim.value,
          ),
        ),
      ),
    );
  }
}
