import 'package:flutter/material.dart';

import '../theme/neurofit_theme.dart';

/// Reusable building blocks for the clean, light NeuroFit UI.
/// All sizes, colors, and type styles come from NeuroFitUi tokens/theme.
enum UiTextStyle {
  display,
  title1,
  title2,
  body,
  bodyStrong,
  caption,
  label,
  stat
}

class UiText extends StatelessWidget {
  const UiText(this.text,
      {super.key, required this.style, this.color, this.maxLines});
  final String text;
  final UiTextStyle style;
  final Color? color;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final textStyle = switch (style) {
      UiTextStyle.display => theme.displayLarge,
      UiTextStyle.title1 => theme.titleLarge,
      UiTextStyle.title2 => theme.titleMedium,
      UiTextStyle.body => theme.bodyLarge,
      UiTextStyle.bodyStrong =>
        theme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      UiTextStyle.caption => theme.bodySmall,
      UiTextStyle.label =>
        theme.labelLarge?.copyWith(color: NeuroFitUiTokens.accentText),
      UiTextStyle.stat => theme.headlineSmall?.copyWith(
          fontSize: NeuroFitUiSpace.statNumberSize,
          height: NeuroFitUiSpace.statNumberLineHeight /
              NeuroFitUiSpace.statNumberSize,
          fontWeight: FontWeight.w700,
          letterSpacing: NeuroFitUiSpace.statNumberTracking,
          fontFeatures: const [FontFeature.tabularFigures()]),
    };
    return Text(text,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: textStyle?.copyWith(color: color));
  }
}

class UiScreen extends StatelessWidget {
  const UiScreen(
      {super.key,
      required this.child,
      this.bottomInset = NeuroFitUiSpace.navContentInset,
      this.padding});
  final Widget child;
  final double bottomInset;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
        color: NeuroFitUiTokens.bg,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: padding ??
                EdgeInsets.fromLTRB(
                  NeuroFitUiSpace.screenPadding,
                  NeuroFitUiSpace.s4,
                  NeuroFitUiSpace.screenPadding,
                  bottomInset,
                ),
            child: child,
          ),
        ),
      );
}

class UiAvatar extends StatelessWidget {
  const UiAvatar(
      {super.key,
      required this.initials,
      this.size = NeuroFitUiSpace.avatarHome,
      this.imageUrl});
  final String initials;
  final double size;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: NeuroFitUiTokens.accentTint,
          shape: BoxShape.circle,
          border: Border.all(
              color: NeuroFitUiTokens.accent.withValues(alpha: .28),
              width: NeuroFitUiSpace.borderEmphasis),
        ),
        child: ClipOval(
          child: imageUrl == null
              ? _fallback
              : Image.network(imageUrl!,
                  fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallback),
        ),
      );

  Widget get _fallback => Center(
        child: UiText(initials,
            style: UiTextStyle.bodyStrong, color: NeuroFitUiTokens.accentText),
      );
}

class UiIconButton extends StatelessWidget {
  const UiIconButton(
      {super.key,
      required this.icon,
      required this.label,
      this.onPressed,
      this.showDot = false});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool showDot;

  @override
  Widget build(BuildContext context) => Semantics(
        excludeSemantics: true,
        button: true,
        label: label,
        child: SizedBox.square(
          dimension: 44,
          child: Stack(clipBehavior: Clip.none, children: [
            IconButton(
                onPressed: onPressed,
                tooltip: label,
                icon: Icon(icon, size: NeuroFitUiSpace.iconLarge),
                style: IconButton.styleFrom(
                    foregroundColor: NeuroFitUiTokens.ink,
                    backgroundColor: NeuroFitUiTokens.surface,
                    minimumSize: const Size(NeuroFitUiSpace.touchTarget,
                        NeuroFitUiSpace.touchTarget))),
            if (showDot)
              Positioned(
                  right: NeuroFitUiSpace.s1 / 2,
                  top: NeuroFitUiSpace.s1 / 2,
                  child: Container(
                      width: NeuroFitUiSpace.notificationDot,
                      height: NeuroFitUiSpace.notificationDot,
                      decoration: const BoxDecoration(
                          color: NeuroFitUiTokens.accent,
                          shape: BoxShape.circle))),
          ]),
        ),
      );
}

enum UiButtonVariant { accent, dark, ghost }

class UiPillButton extends StatelessWidget {
  const UiPillButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.icon,
      this.variant = UiButtonVariant.accent,
      this.height = NeuroFitUiSpace.buttonHeight});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final UiButtonVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (variant) {
      UiButtonVariant.accent => (NeuroFitUiTokens.accent, NeuroFitUiTokens.ink),
      UiButtonVariant.dark => (
          NeuroFitUiTokens.surfaceDark,
          NeuroFitUiTokens.inkOnDark
        ),
      UiButtonVariant.ghost => (NeuroFitUiTokens.surface, NeuroFitUiTokens.ink),
    };
    return SizedBox(
        height: height,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              minimumSize: Size(NeuroFitUiSpace.touchTarget, height),
              shape: const StadiumBorder(),
              padding:
                  const EdgeInsets.symmetric(horizontal: NeuroFitUiSpace.s6)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: NeuroFitUiSpace.iconMedium),
              const SizedBox(width: NeuroFitUiSpace.s2)
            ],
            Text(label),
          ]),
        ));
  }
}

class UiChip extends StatelessWidget {
  const UiChip(
      {super.key, required this.label, required this.selected, this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        excludeSemantics: true,
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? NeuroFitUiTokens.ink : NeuroFitUiTokens.surface,
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: NeuroFitUiSpace.chipHeight),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: NeuroFitUiSpace.s4),
                child: Center(
                  child: UiText(
                    label,
                    style: UiTextStyle.bodyStrong,
                    color: selected
                        ? NeuroFitUiTokens.inkOnDark
                        : NeuroFitUiTokens.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class UiBadge extends StatelessWidget {
  const UiBadge(
      {super.key, required this.label, this.icon = Icons.stars_rounded});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            color: NeuroFitUiTokens.accentTint,
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill)),
        child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: NeuroFitUiSpace.s3, vertical: NeuroFitUiSpace.s2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon,
                  size: NeuroFitUiSpace.iconSmall,
                  color: NeuroFitUiTokens.accentText),
              const SizedBox(width: NeuroFitUiSpace.s1),
              UiText(label,
                  style: UiTextStyle.label, color: NeuroFitUiTokens.accentText),
            ])),
      );
}

class UiSurfaceCard extends StatelessWidget {
  const UiSurfaceCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(NeuroFitUiSpace.cardPadding),
      this.onTap});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: NeuroFitUiTokens.surface,
        borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
            child: Padding(padding: padding, child: child)),
      );
}

class UiDarkStatsCard extends StatelessWidget {
  const UiDarkStatsCard(
      {super.key,
      required this.stats,
      required this.progress,
      this.progressLabel = 'Progress',
      this.actionLabel = 'Edit',
      this.onAction});
  final List<({String value, String label})> stats;
  final double progress;
  final String progressLabel;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    assert(stats.length == 3);
    return Container(
      padding: const EdgeInsets.all(NeuroFitUiSpace.cardPadding),
      decoration: BoxDecoration(
          color: NeuroFitUiTokens.surfaceDark,
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0)
              Container(
                  width: NeuroFitUiSpace.borderStroke,
                  height: NeuroFitUiSpace.statDividerHeight,
                  margin: const EdgeInsets.symmetric(
                      horizontal: NeuroFitUiSpace.s3),
                  color:
                      NeuroFitUiTokens.inkOnDarkMuted.withValues(alpha: .28)),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  UiText(stats[i].value,
                      style: UiTextStyle.stat,
                      color: i == 2
                          ? NeuroFitUiTokens.accent
                          : NeuroFitUiTokens.inkOnDark),
                  UiText(stats[i].label,
                      style: UiTextStyle.caption,
                      color: NeuroFitUiTokens.inkOnDarkMuted),
                ])),
          ]
        ]),
        const SizedBox(height: NeuroFitUiSpace.s4),
        ClipRRect(
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill),
            child: LinearProgressIndicator(
                value: progress.clamp(0, 1),
                minHeight: NeuroFitUiSpace.progressTrackHeight,
                backgroundColor: NeuroFitUiTokens.surfaceDark2,
                color: NeuroFitUiTokens.accent)),
        const SizedBox(height: NeuroFitUiSpace.s2),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
            child: UiText(
              progressLabel,
              style: UiTextStyle.caption,
              color: NeuroFitUiTokens.inkOnDarkMuted,
              maxLines: 2,
            ),
          ),
          TextButton(
              onPressed: onAction,
              child: Text(actionLabel,
                  style: const TextStyle(color: NeuroFitUiTokens.accent))),
        ]),
      ]),
    );
  }
}

class UiStatTile extends StatelessWidget {
  const UiStatTile(
      {super.key,
      required this.label,
      required this.value,
      required this.icon,
      this.dark = false});
  final String label;
  final String value;
  final IconData icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? NeuroFitUiTokens.surfaceDark : NeuroFitUiTokens.surface;
    final fg = dark ? NeuroFitUiTokens.inkOnDark : NeuroFitUiTokens.ink;
    return Container(
        padding: const EdgeInsets.all(NeuroFitUiSpace.s4),
        decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon,
              size: NeuroFitUiSpace.iconLarge,
              color:
                  dark ? NeuroFitUiTokens.accent : NeuroFitUiTokens.inkMuted),
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiText(value,
              style: UiTextStyle.stat,
              color: dark ? NeuroFitUiTokens.accent : fg),
          UiText(label,
              style: UiTextStyle.caption,
              color: dark
                  ? NeuroFitUiTokens.inkOnDarkMuted
                  : NeuroFitUiTokens.inkMuted),
        ]));
  }
}

class UiListRow extends StatelessWidget {
  const UiListRow(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => UiSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(NeuroFitUiSpace.s3),
        child: Row(children: [
          Container(
              width: NeuroFitUiSpace.touchTarget,
              height: NeuroFitUiSpace.touchTarget,
              decoration: BoxDecoration(
                  color: NeuroFitUiTokens.bg,
                  borderRadius: BorderRadius.circular(NeuroFitUiRadius.md)),
              child: Icon(icon,
                  size: NeuroFitUiSpace.iconLarge,
                  color: NeuroFitUiTokens.ink)),
          const SizedBox(width: NeuroFitUiSpace.s3),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                UiText(title, style: UiTextStyle.bodyStrong),
                UiText(subtitle,
                    style: UiTextStyle.caption,
                    color: NeuroFitUiTokens.inkMuted),
              ])),
          const Icon(Icons.chevron_right_rounded,
              color: NeuroFitUiTokens.inkMuted),
        ]),
      );
}

class UiItemCard extends StatelessWidget {
  const UiItemCard(
      {super.key,
      required this.category,
      required this.title,
      required this.value,
      required this.meta});
  final String category;
  final String title;
  final String value;
  final String meta;

  @override
  Widget build(BuildContext context) => UiSurfaceCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UiText(category, style: UiTextStyle.label),
        const SizedBox(height: NeuroFitUiSpace.s2),
        Row(children: [
          Expanded(child: UiText(title, style: UiTextStyle.bodyStrong)),
          UiText(value, style: UiTextStyle.bodyStrong)
        ]),
        const SizedBox(height: NeuroFitUiSpace.s2),
        UiText(meta,
            style: UiTextStyle.caption, color: NeuroFitUiTokens.inkMuted),
      ]));
}

class UiHeroCtaCard extends StatelessWidget {
  const UiHeroCtaCard(
      {super.key,
      required this.title,
      required this.caption,
      required this.onTap});
  final String title;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: NeuroFitUiTokens.accent,
        borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
            child: Padding(
                padding: const EdgeInsets.all(NeuroFitUiSpace.cardPadding),
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        UiText(title, style: UiTextStyle.bodyStrong),
                        UiText(caption, style: UiTextStyle.caption),
                      ])),
                  Container(
                      width: NeuroFitUiSpace.touchTarget,
                      height: NeuroFitUiSpace.touchTarget,
                      decoration: const BoxDecoration(
                          color: NeuroFitUiTokens.ink, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded,
                          color: NeuroFitUiTokens.inkOnDark)),
                ]))),
      );
}

class UiMovementPreviewCard extends StatelessWidget {
  const UiMovementPreviewCard(
      {super.key, this.onConfirm, this.actionLabel = 'Preview'});
  final VoidCallback? onConfirm;
  final String actionLabel;

  @override
  Widget build(BuildContext context) => Container(
        height: NeuroFitUiSpace.previewHeight,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: NeuroFitUiTokens.surfaceDark,
            borderRadius: BorderRadius.circular(NeuroFitUiRadius.xl)),
        child: Stack(children: [
          const Positioned.fill(
              child: CustomPaint(painter: _MovementPatternPainter())),
          const Positioned(
              left: NeuroFitUiSpace.s4,
              top: NeuroFitUiSpace.s4,
              child: UiText('Movement pattern preview',
                  style: UiTextStyle.caption,
                  color: NeuroFitUiTokens.inkOnDarkMuted)),
          Positioned(
              right: NeuroFitUiSpace.s3,
              bottom: NeuroFitUiSpace.s3,
              child: UiPillButton(
                  label: actionLabel,
                  icon: Icons.play_arrow_rounded,
                  variant: UiButtonVariant.ghost,
                  height: NeuroFitUiSpace.buttonCompactHeight,
                  onPressed: onConfirm)),
        ]),
      );
}

class _MovementPatternPainter extends CustomPainter {
  const _MovementPatternPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = NeuroFitUiTokens.inkOnDark.withValues(alpha: .06)
      ..strokeWidth = NeuroFitUiSpace.borderStroke;
    for (double x = NeuroFitUiSpace.movementGridInset;
        x < size.width;
        x += NeuroFitUiSpace.movementGrid) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = NeuroFitUiSpace.movementGridInset;
        y < size.height;
        y += NeuroFitUiSpace.movementGrid) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final path = Path()
      ..moveTo(size.width * NeuroFitUiSpace.curvePreviewStartX,
          size.height * NeuroFitUiSpace.curvePreviewLowY)
      ..quadraticBezierTo(
          size.width * NeuroFitUiSpace.curvePreviewControlX,
          size.height * NeuroFitUiSpace.curvePreviewHighY,
          size.width * NeuroFitUiSpace.curvePreviewEndX,
          size.height * NeuroFitUiSpace.curvePreviewEndY);
    final dot = Paint()
      ..color = NeuroFitUiTokens.accent
      ..style = PaintingStyle.fill;
    final metric = path.computeMetrics().first;
    for (double d = 0;
        d <= metric.length;
        d += NeuroFitUiSpace.s2 + NeuroFitUiSpace.s2 / 4) {
      canvas.drawCircle(metric.getTangentForOffset(d)!.position,
          NeuroFitUiSpace.movementPoint, dot);
    }
    canvas.drawCircle(
        Offset(size.width * NeuroFitUiSpace.curvePreviewStartX,
            size.height * NeuroFitUiSpace.curvePreviewLowY),
        NeuroFitUiSpace.movementMarker,
        dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class UiFloatingTabBar extends StatelessWidget {
  const UiFloatingTabBar(
      {super.key,
      required this.selected,
      required this.onSelect,
      required this.onVisionCoach});
  final String selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onVisionCoach;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              NeuroFitUiSpace.s4, 0, NeuroFitUiSpace.s4, NeuroFitUiSpace.s4),
          child: Container(
            height: NeuroFitUiSpace.navHeight,
            padding: const EdgeInsets.symmetric(horizontal: NeuroFitUiSpace.s2),
            decoration: BoxDecoration(
              color: NeuroFitUiTokens.bg,
              borderRadius: BorderRadius.circular(NeuroFitUiRadius.xl),
              boxShadow: const [NeuroFitUiElevation.floating],
            ),
            child: Row(children: [
              _TabItem(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  selected: selected == 'Home',
                  onTap: () => onSelect('Home')),
              _TabItem(
                  label: 'Workouts',
                  icon: Icons.fitness_center_outlined,
                  selected: selected == 'Workouts',
                  onTap: () => onSelect('Workouts')),
              Expanded(
                child: Center(
                  child: Semantics(
                    label: 'Open Vision Coach',
                    button: true,
                    child: SizedBox.square(
                      dimension: NeuroFitUiSpace.navActionSize,
                      child: FilledButton(
                        onPressed: onVisionCoach,
                        style: FilledButton.styleFrom(
                          backgroundColor: NeuroFitUiTokens.ink,
                          foregroundColor: NeuroFitUiTokens.inkOnDark,
                          shape: const CircleBorder(),
                          padding: EdgeInsets.zero,
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: NeuroFitUiSpace.iconExtraLarge),
                      ),
                    ),
                  ),
                ),
              ),
              _TabItem(
                  label: 'Activity',
                  icon: Icons.insights_outlined,
                  selected: selected == 'Activity',
                  onTap: () => onSelect('Activity')),
              _TabItem(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  selected: selected == 'Profile',
                  onTap: () => onSelect('Profile')),
            ]),
          ),
        ),
      );
}

class _TabItem extends StatelessWidget {
  const _TabItem(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
      child: Semantics(
          selected: selected,
          button: true,
          label: label,
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(NeuroFitUiRadius.md),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: NeuroFitUiSpace.navIconSurface,
                      height: NeuroFitUiSpace.navIconSurface,
                      decoration: BoxDecoration(
                        color: selected
                            ? NeuroFitUiTokens.accentTint
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        size: NeuroFitUiSpace.iconLarge,
                        color: selected
                            ? NeuroFitUiTokens.accent
                            : NeuroFitUiTokens.ink.withValues(alpha: .7),
                      ),
                    ),
                    const SizedBox(height: NeuroFitUiSpace.s1),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: NeuroFitUiSpace.navLabelSize,
                            height: NeuroFitUiSpace.navLabelLineHeight,
                            color: selected
                                ? NeuroFitUiTokens.accentText
                                : NeuroFitUiTokens.ink.withValues(alpha: .7))),
                  ]))));
}

class UiSkeletonBlock extends StatelessWidget {
  const UiSkeletonBlock(
      {super.key,
      this.width,
      this.height = NeuroFitUiSpace.skeletonHeight,
      this.radius = NeuroFitUiRadius.sm});
  final double? width;
  final double height;
  final double radius;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: .55, end: 1),
        duration: NeuroFitUiMotion.slow,
        curve: Curves.easeInOut,
        builder: (context, opacity, child) =>
            Opacity(opacity: opacity, child: child),
        child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
                color: NeuroFitUiTokens.surface,
                borderRadius: BorderRadius.circular(radius))),
      );
}

class UiEmptyState extends StatelessWidget {
  const UiEmptyState(
      {super.key,
      required this.title,
      required this.help,
      required this.action,
      required this.onAction,
      this.icon = Icons.inbox_outlined});
  final String title, help, action;
  final VoidCallback onAction;
  final IconData icon;
  @override
  Widget build(BuildContext context) => _FeedbackState(
      icon: icon, title: title, help: help, action: action, onAction: onAction);
}

class UiErrorState extends StatelessWidget {
  const UiErrorState(
      {super.key,
      required this.title,
      required this.help,
      required this.onRetry});
  final String title, help;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => _FeedbackState(
      icon: Icons.error_outline_rounded,
      title: title,
      help: help,
      action: 'Try again',
      onAction: onRetry,
      error: true);
}

class _FeedbackState extends StatelessWidget {
  const _FeedbackState(
      {required this.icon,
      required this.title,
      required this.help,
      required this.action,
      required this.onAction,
      this.error = false});
  final IconData icon;
  final String title, help, action;
  final VoidCallback onAction;
  final bool error;
  @override
  Widget build(BuildContext context) => UiSurfaceCard(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon,
            size: NeuroFitUiSpace.iconExtraLarge,
            color: error ? NeuroFitUiTokens.danger : NeuroFitUiTokens.inkMuted),
        const SizedBox(height: NeuroFitUiSpace.s2),
        UiText(title, style: UiTextStyle.bodyStrong),
        UiText(help,
            style: UiTextStyle.caption, color: NeuroFitUiTokens.inkMuted),
        const SizedBox(height: NeuroFitUiSpace.s3),
        UiPillButton(label: action, onPressed: onAction),
      ]));
}
