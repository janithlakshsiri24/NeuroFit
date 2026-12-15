import 'package:flutter/material.dart';
import '../config/theme.dart';

/// An Apple-style tactile Card Button featuring a rounded squircle container,
/// a left-tinted icon badge, stacked typography, and an iOS chevron or trailing badge.
class AppleCardButton extends StatefulWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final Color? iconBgColor;
  final bool isPrimaryHighlight;
  final EdgeInsetsGeometry padding;

  const AppleCardButton({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.iconBgColor,
    this.isPrimaryHighlight = false,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  State<AppleCardButton> createState() => _AppleCardButtonState();
}

class _AppleCardButtonState extends State<AppleCardButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (widget.onTap != null) _animController.forward();
  }

  void _onTapUp(TapUpDetails _) {
    if (widget.onTap != null) _animController.reverse();
  }

  void _onTapCancel() {
    if (widget.onTap != null) _animController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = widget.iconColor ??
        (widget.isPrimaryHighlight ? const Color(0xFF080D09) : NF.accent);
    final effectiveIconBgColor = widget.iconBgColor ??
        (widget.isPrimaryHighlight
            ? NF.accent
            : NF.accent.withValues(alpha: 0.16));

    final cardBg = widget.isPrimaryHighlight ? NF.accent : NF.surface;
    final titleColor = widget.isPrimaryHighlight
        ? const Color(0xFF080D09)
        : NF.textPrimary;
    final subtitleColor = widget.isPrimaryHighlight
        ? const Color(0xFF080D09).withValues(alpha: 0.75)
        : NF.textSecondary;
    final chevronColor = widget.isPrimaryHighlight
        ? const Color(0xFF080D09).withValues(alpha: 0.6)
        : NF.textMuted;

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: widget.onTap,
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(NF.radiusLg),
            border: Border.all(
              color: widget.isPrimaryHighlight
                  ? NF.accent
                  : NF.border,
              width: 1,
            ),
            boxShadow: widget.isPrimaryHighlight ? NF.voltGlow : NF.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: effectiveIconBgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  widget.icon,
                  color: effectiveIconColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle!,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: subtitleColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              widget.trailing ??
                  Icon(
                    Icons.chevron_right_rounded,
                    color: chevronColor,
                    size: 22,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An Apple-style inset grouped container that bundles related actions or list
/// items into a single continuous squircle card with hairline internal dividers.
class AppleInsetGroup extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  const AppleInsetGroup({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: NF.surface,
        borderRadius: BorderRadius.circular(NF.radiusXl),
        border: Border.all(color: NF.border, width: 1),
        boxShadow: NF.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              const Divider(
                height: 1,
                thickness: 0.6,
                indent: 58,
                color: NF.border,
              ),
          ],
        ],
      ),
    );
  }
}

/// An Apple-style high-impact Primary Pill Button anchored with Nike Volt /
/// Google Lemongrass glow physics and high-contrast typography.
class ApplePrimaryPillButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final double height;
  final double? width;

  const ApplePrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.height = 56,
    this.width,
  });

  @override
  State<ApplePrimaryPillButton> createState() => _ApplePrimaryPillButtonState();
}

class _ApplePrimaryPillButtonState extends State<ApplePrimaryPillButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.onPressed != null && !widget.loading) _controller.forward();
  }

  void _handleTapUp(TapUpDetails _) {
    if (widget.onPressed != null && !widget.loading) _controller.reverse();
  }

  void _handleTapCancel() {
    if (widget.onPressed != null && !widget.loading) _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null && !widget.loading;

    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: isEnabled ? widget.onPressed : null,
        child: Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: isEnabled ? NF.mintGradient : null,
            color: isEnabled ? null : NF.surface2,
            borderRadius: BorderRadius.circular(NF.radiusPill),
            boxShadow: isEnabled ? NF.voltGlow : null,
          ),
          alignment: Alignment.center,
          child: widget.loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF080D09)),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        color: isEnabled
                            ? const Color(0xFF080D09)
                            : NF.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isEnabled
                            ? const Color(0xFF080D09)
                            : NF.textMuted,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
