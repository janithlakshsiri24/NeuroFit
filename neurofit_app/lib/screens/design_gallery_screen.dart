import 'package:flutter/material.dart';

import '../config/routes.dart';
import '../theme/neurofit_theme.dart';
import '../widgets/design_system_components.dart';

/// Interactive component playground. Any numbers shown are explicitly previews.
class DesignGalleryScreen extends StatefulWidget {
  const DesignGalleryScreen({super.key});

  @override
  State<DesignGalleryScreen> createState() => _DesignGalleryScreenState();
}

class _DesignGalleryScreenState extends State<DesignGalleryScreen> {
  String _selectedChip = 'Selected';
  int _selectedTab = 0;
  bool _previewRecovered = false;
  bool _darkActionSelected = false;
  bool _secondaryActionSelected = false;
  bool _notificationsEnabled = true;

  void _openTab(int index) {
    if (index == 2) {
      Navigator.pushNamed(context, AppRoutes.visionCoach);
      return;
    }
    Navigator.pushReplacementNamed(context, AppRoutes.home,
        arguments: index < 2 ? index : index - 1);
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: NeuroFitUiTheme.light,
        child: Scaffold(
          backgroundColor: NeuroFitUiTokens.bg,
          body: UiScreen(
            bottomInset: NeuroFitUiSpace.navContentInset,
            child: _GalleryContent(
              selectedChip: _selectedChip,
              onChipSelected: (value) => setState(() => _selectedChip = value),
              previewRecovered: _previewRecovered,
              darkActionSelected: _darkActionSelected,
              secondaryActionSelected: _secondaryActionSelected,
              notificationsEnabled: _notificationsEnabled,
              onPrimaryAction: () => _openTab(1),
              onDarkAction: () =>
                  setState(() => _darkActionSelected = !_darkActionSelected),
              onSecondaryAction: () => setState(
                  () => _secondaryActionSelected = !_secondaryActionSelected),
              onNotificationToggle: () => setState(
                  () => _notificationsEnabled = !_notificationsEnabled),
              onStatsAction: () => _openTab(3),
              onHeroAction: () => _openTab(1),
              onMovementAction: () => _openTab(2),
              onRetryPreview: () =>
                  setState(() => _previewRecovered = !_previewRecovered),
            ),
          ),
          bottomNavigationBar: UiFloatingTabBar(
            selected: const [
              'Home',
              'Workouts',
              'Vision Coach',
              'Activity',
              'Profile'
            ][_selectedTab],
            onSelect: (tab) {
              final index = switch (tab) {
                'Home' => 0,
                'Workouts' => 1,
                'Activity' => 3,
                'Profile' => 4,
                _ => _selectedTab,
              };
              setState(() => _selectedTab = index);
              _openTab(index);
            },
            onVisionCoach: () => _openTab(2),
          ),
        ),
      );
}

class _GalleryContent extends StatelessWidget {
  const _GalleryContent({
    required this.selectedChip,
    required this.onChipSelected,
    required this.previewRecovered,
    required this.darkActionSelected,
    required this.secondaryActionSelected,
    required this.notificationsEnabled,
    required this.onPrimaryAction,
    required this.onDarkAction,
    required this.onSecondaryAction,
    required this.onNotificationToggle,
    required this.onStatsAction,
    required this.onHeroAction,
    required this.onMovementAction,
    required this.onRetryPreview,
  });

  final String selectedChip;
  final ValueChanged<String> onChipSelected;
  final bool previewRecovered;
  final bool darkActionSelected;
  final bool secondaryActionSelected;
  final bool notificationsEnabled;
  final VoidCallback onPrimaryAction;
  final VoidCallback onDarkAction;
  final VoidCallback onSecondaryAction;
  final VoidCallback onNotificationToggle;
  final VoidCallback onStatsAction;
  final VoidCallback onHeroAction;
  final VoidCallback onMovementAction;
  final VoidCallback onRetryPreview;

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
                  UiText('Interactive components · tap to try',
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
                        onPressed: onPrimaryAction),
                    UiPillButton(
                        label: darkActionSelected
                            ? 'Dark action · selected'
                            : 'Dark action',
                        variant: UiButtonVariant.dark,
                        onPressed: onDarkAction),
                    UiPillButton(
                        label: secondaryActionSelected
                            ? 'Secondary · selected'
                            : 'Secondary',
                        variant: UiButtonVariant.ghost,
                        onPressed: onSecondaryAction),
                    UiChip(
                        label: 'Selected',
                        selected: selectedChip == 'Selected',
                        onTap: () => onChipSelected('Selected')),
                    UiChip(
                        label: 'Available',
                        selected: selectedChip == 'Available',
                        onTap: () => onChipSelected('Available')),
                    const UiBadge(label: 'Preview badge'),
                    UiIconButton(
                        icon: Icons.notifications_none_rounded,
                        label: notificationsEnabled
                            ? 'Turn gallery notification indicator off'
                            : 'Turn gallery notification indicator on',
                        showDot: notificationsEnabled,
                        onPressed: onNotificationToggle),
                  ])),
          _section(
              'Surfaces and stats',
              Column(children: [
                const UiSurfaceCard(
                    child: UiText('Surface card · component preview',
                        style: UiTextStyle.bodyStrong)),
                const SizedBox(height: NeuroFitUiSpace.s3),
                UiDarkStatsCard(
                  stats: const [
                    (value: '—', label: 'Sessions'),
                    (value: '—', label: 'Readiness days'),
                    (value: '—', label: 'Form checks')
                  ],
                  progress: previewRecovered ? .5 : 0,
                  progressLabel: 'Sample values · no personal data',
                  actionLabel: 'Open Activity',
                  onAction: onStatsAction,
                ),
                const SizedBox(height: NeuroFitUiSpace.s3),
                const Row(children: [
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
              Column(children: [
                UiListRow(
                    icon: Icons.history_rounded,
                    title: 'Workout history',
                    subtitle: 'Open the Activity tab',
                    onTap: () => Navigator.pushReplacementNamed(
                        context, AppRoutes.home,
                        arguments: 2)),
                SizedBox(height: NeuroFitUiSpace.s3),
                UiItemCard(
                    category: 'SESSION PREVIEW',
                    title: 'Strength workout',
                    value: '—',
                    meta: 'Static example · no stored data'),
              ])),
          _section(
              'Hero action and movement preview',
              Column(children: [
                UiHeroCtaCard(
                    title: 'Start a workout',
                    caption: 'Open workout plans',
                    onTap: onHeroAction),
                const SizedBox(height: NeuroFitUiSpace.s3),
                UiMovementPreviewCard(
                    actionLabel: 'Open Vision Coach',
                    onConfirm: onMovementAction),
              ])),
          _section(
              'Loading and feedback states',
              Column(children: [
                if (previewRecovered)
                  UiEmptyState(
                    title: 'Preview ready',
                    help: 'The gallery retry action is working.',
                    action: 'Retry again',
                    onAction: onRetryPreview,
                  )
                else ...[
                  const UiSkeletonBlock(
                      width: NeuroFitUiSpace.skeletonPreviewWidth,
                      height: NeuroFitUiSpace.skeletonHeight),
                  const SizedBox(height: NeuroFitUiSpace.s3),
                  UiEmptyState(
                      title: 'No sessions yet',
                      help: 'Completed sessions will appear here.',
                      action: 'Open Workouts',
                      onAction: () => Navigator.pushReplacementNamed(
                          context, AppRoutes.home,
                          arguments: 1)),
                  const SizedBox(height: NeuroFitUiSpace.s3),
                  UiErrorState(
                      title: 'Preview error state',
                      help: 'Retry to see the component change state.',
                      onRetry: onRetryPreview),
                ],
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
