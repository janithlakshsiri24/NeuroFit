import 'package:flutter/material.dart';

import '../theme/neurofit_theme.dart';

/// A surface for 1x1, 2x1, and 2x2 grid content. The parent grid owns sizing.
class BentoCard extends StatefulWidget {
  const BentoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.elevated = false,
    this.glowColor,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool elevated;
  final Color? glowColor;
  final String? semanticLabel;

  @override
  State<BentoCard> createState() => _BentoCardState();
}

class _BentoCardState extends State<BentoCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final surface =
        widget.elevated ? NeuroFitTokens.elevated : NeuroFitTokens.card;

    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: NeuroFitTokens.cardBorder,
            borderRadius: BorderRadius.circular(NeuroFitTokens.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(1),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(
                NeuroFitTokens.cardRadius - 1,
              ),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  color: surface,
                  gradient: widget.glowColor == null
                      ? null
                      : RadialGradient(
                          center: const Alignment(-0.8, -1),
                          radius: 1.5,
                          colors: [
                            Color.alphaBlend(
                              widget.glowColor!.withValues(alpha: 0.11),
                              surface,
                            ),
                            surface,
                          ],
                        ),
                  borderRadius: BorderRadius.circular(
                    NeuroFitTokens.cardRadius - 1,
                  ),
                ),
                child: InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: widget.onTap == null
                      ? null
                      : (pressed) => setState(() => _pressed = pressed),
                  child: Padding(
                    padding: widget.padding,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
