import 'package:flutter/material.dart';

import '../config/routes.dart';
import '../theme/neurofit_theme.dart';
import '../widgets/design_system_components.dart';

/// Internal static preview of Phase 2 components. Values shown here are
/// illustrative component examples, not a user's profile or workout data.
class DesignGalleryScreen extends StatelessWidget {
  const DesignGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) => Theme(
        data: NeuroFitUiTheme.light,
        child: Builder(
            builder: (context) => Scaffold(
                  backgroundColor: NeuroFitUiTokens.bg,
                  body: const UiScreen(
                    bottomInset: NeuroFitUiSpace.navContentInset,
                    child: _GalleryContent(),
                  ),
                  bottomNavigationBar: UiFloatingTabBar(
                    selected: 'Home',
                    onSelect: (_) {},
                    onVisionCoach: () =>
                        Navigator.pushNamed(context, AppRoutes.visionCoach),
                  ),
                )),
      );
}

class _GalleryContent extends StatelessWidget {
  const _GalleryContent();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  UiText('Design Gallery', style: UiTextStyle.title1),
                  UiText('Phase 2 · static component previews',
                      style: UiTextStyle.caption,
                      color: NeuroFitUiTokens.inkMuted),
                ])),
            UiAvatar(initials: 'NF'),
          ]),
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          _section(
              'Typography',
              const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText('Training, made clear', style: UiTextStyle.display),
                    UiText('Profile name', style: UiTextStyle.title1),
                    UiText('Section title', style: UiTextStyle.title2),
                    UiText('Workout session', style: UiTextStyle.body),
                    UiText('Emphasized metric', style: UiTextStyle.bodyStrong),
                    UiText('Supporting detail',
                        style: UiTextStyle.caption,
                        color: NeuroFitUiTokens.inkMuted),
                    UiText('SECTION LABEL', style: UiTextStyle.label),
                    UiText('—', style: UiTextStyle.stat),
                  ])),
          _section(
              'Profile avatar',
              const UiSurfaceCard(
                child: Row(children: [
                  UiAvatar(initials: 'NF', size: NeuroFitUiSpace.avatarProfile),
                  SizedBox(width: NeuroFitUiSpace.s3),
                  Expanded(
                    child: UiText('Initials fallback · profile size',
                        style: UiTextStyle.bodyStrong),
                  ),
                ]),
              )),
          _section(
              'Actions and badges',
              Wrap(
                  spacing: NeuroFitUiSpace.s2,
                  runSpacing: NeuroFitUiSpace.s2,
                  children: [
                    UiPillButton(
                        label: 'Primary action',
                        icon: Icons.play_arrow_rounded,
                        onPressed: () {}),
                    UiPillButton(
                        label: 'Dark action',
                        variant: UiButtonVariant.dark,
                        onPressed: () {}),
                    UiPillButton(
                        label: 'Secondary',
                        variant: UiButtonVariant.ghost,
                        onPressed: () {}),
                    const UiChip(label: 'Selected', selected: true),
                    const UiChip(label: 'Available', selected: false),
                    const UiBadge(label: 'Preview badge'),
                    UiIconButton(
                        icon: Icons.notifications_none_rounded,
                        label: 'Notifications',
                        showDot: true,
                        onPressed: () {}),
                  ])),
          _section(
              'Surfaces and stats',
              const Column(children: [
                UiSurfaceCard(
                    child: UiText('Surface card · component preview',
                        style: UiTextStyle.bodyStrong)),
                SizedBox(height: NeuroFitUiSpace.s3),
                UiDarkStatsCard(
                  stats: [
                    (value: '—', label: 'Sessions'),
                    (value: '—', label: 'Readiness days'),
                    (value: '—', label: 'Form checks')
                  ],
                  progress: 0,
                  progressLabel: 'Illustrative progress',
                  actionLabel: 'Edit',
                ),
                SizedBox(height: NeuroFitUiSpace.s3),
                Row(children: [
                  Expanded(
                      child: UiStatTile(
                          label: 'Sessions',
                          value: '—',
                          icon: Icons.fitness_center_outlined)),
                  SizedBox(width: NeuroFitUiSpace.s3),
                  Expanded(
                      child: UiStatTile(
                          label: 'Readiness',
                          value: '—',
                          icon: Icons.monitor_heart_outlined,
                          dark: true)),
                ]),
              ])),
          _section(
              'Rows and activity item',
              const Column(children: [
                UiListRow(
                    icon: Icons.history_rounded,
                    title: 'Workout history',
                    subtitle: 'TrainingStore records'),
                SizedBox(height: NeuroFitUiSpace.s3),
                UiItemCard(
                    category: 'SESSION PREVIEW',
                    title: 'Strength workout',
                    value: '—',
                    meta: 'Static example · no stored data'),
              ])),
          _section(
              'Hero action and movement preview',
              const Column(children: [
                UiHeroCtaCard(
                    title: 'Start a workout',
                    caption: 'Primary action card preview',
                    onTap: _noop),
                SizedBox(height: NeuroFitUiSpace.s3),
                UiMovementPreviewCard(),
              ])),
          _section(
              'Loading and feedback states',
              const Column(children: [
                UiSkeletonBlock(
                    width: NeuroFitUiSpace.skeletonPreviewWidth,
                    height: NeuroFitUiSpace.skeletonHeight),
                SizedBox(height: NeuroFitUiSpace.s3),
                UiEmptyState(
                    title: 'No sessions yet',
                    help: 'Completed sessions will appear here.',
                    action: 'View workouts',
                    onAction: _noop),
                SizedBox(height: NeuroFitUiSpace.s3),
                UiErrorState(
                    title: 'Could not load preview',
                    help: 'Check your connection and try again.',
                    onRetry: _noop),
              ])),
        ],
      );

  static Widget _section(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: NeuroFitUiSpace.sectionGap),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UiText(title, style: UiTextStyle.title2),
          const SizedBox(height: NeuroFitUiSpace.s3),
          child,
        ]),
      );
}

void _noop() {}
