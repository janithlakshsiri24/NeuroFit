import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/exercise_guidance_service.dart';
import '../../services/pose_analysis.dart';
import '../../theme/neurofit_theme.dart';
import '../vision_coach_hud.dart';

typedef ExternalYouTubeLauncher = Future<bool> Function(Uri uri);

/// Image, written steps, and explicit capability information for one exercise.
class ExerciseGuidanceViewer extends StatefulWidget {
  const ExerciseGuidanceViewer({
    super.key,
    required this.guidance,
    this.externalLauncher,
  });

  final ExerciseGuidance guidance;
  final ExternalYouTubeLauncher? externalLauncher;

  @override
  State<ExerciseGuidanceViewer> createState() => _ExerciseGuidanceViewerState();
}

class _ExerciseGuidanceViewerState extends State<ExerciseGuidanceViewer> {
  int _position = 0;

  AnalysisSupportTier get _supportTier =>
      ExerciseFormRuleRegistry.forName(widget.guidance.name)?.supportTier ??
      AnalysisSupportTier.guidanceOnly;

  String get _tierLabel => switch (_supportTier) {
        AnalysisSupportTier.fullLiveForm => 'AI Live Form',
        AnalysisSupportTier.tempoRepOnly => 'Rep & Tempo',
        AnalysisSupportTier.guidanceOnly => 'Guidance Mode',
      };

  Future<void> _watchOnYouTube() async {
    final uri = ExerciseGuidanceService.youtubeSearchUri(widget.guidance.name);
    final launcher = widget.externalLauncher ??
        (url) => launchUrl(url, mode: LaunchMode.externalApplication);
    final opened = await launcher(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('YouTube could not be opened on this device.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final guidance = widget.guidance;
    final imageUrl = ExerciseImageResolver.imageUrl(
      guidance.imageFolder,
      _position,
    );

    return Scaffold(
      backgroundColor: NeuroFitUiTokens.bg,
      appBar: AppBar(
        title:
            Text(guidance.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: NeuroFitUiTokens.bg,
        foregroundColor: NeuroFitUiTokens.ink,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              decoration: BoxDecoration(
                color: NeuroFitUiTokens.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: _GuidanceImage(
                      url: imageUrl,
                      positionLabel:
                          _position == 0 ? 'Start position' : 'Peak position',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _PositionButton(
                            label: 'Start',
                            selected: _position == 0,
                            onPressed: () => setState(() => _position = 0),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PositionButton(
                            label: 'Peak rep',
                            selected: _position == 1,
                            onPressed: () => setState(() => _position = 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _CapabilityBadge(label: _tierLabel),
                if (guidance.equipment.isNotEmpty)
                  _DetailChip(
                    icon: Icons.fitness_center_rounded,
                    label: guidance.equipment,
                  ),
              ],
            ),
            if (guidance.primaryMuscle.isNotEmpty ||
                guidance.secondaryMuscles.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Muscles worked',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: NeuroFitUiTokens.ink,
                  )),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (guidance.primaryMuscle.isNotEmpty)
                    _MuscleChip(
                      label: guidance.primaryMuscle,
                      primary: true,
                    ),
                  for (final muscle in guidance.secondaryMuscles)
                    _MuscleChip(label: muscle),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const Text('How to perform it',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: NeuroFitUiTokens.ink,
                )),
            const SizedBox(height: 10),
            if (guidance.steps.isEmpty)
              const _EmptyInstructions()
            else
              for (var i = 0; i < guidance.steps.length; i++)
                _InstructionStep(number: i + 1, text: guidance.steps[i]),
            const SizedBox(height: 20),
            if (_supportTier != AnalysisSupportTier.guidanceOnly)
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => VisionCoachHud(
                      exerciseName: guidance.name,
                    ),
                  ),
                ),
                icon: const Icon(Icons.center_focus_strong_rounded),
                label: const Text('Open Vision Coach'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: NeuroFitUiTokens.accent,
                  foregroundColor: NeuroFitUiTokens.ink,
                ),
              )
            else
              const Text(
                'Live camera grading is not supported for this movement. Use the steps and images above as your guide.',
                style:
                    TextStyle(color: NeuroFitUiTokens.inkMuted, height: 1.45),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _watchOnYouTube,
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Watch tutorial in YouTube app'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: NeuroFitUiTokens.ink,
                side: const BorderSide(color: NeuroFitUiTokens.border),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidanceImage extends StatelessWidget {
  const _GuidanceImage({required this.url, required this.positionLabel});

  final String? url;
  final String positionLabel;

  @override
  Widget build(BuildContext context) {
    if (url == null) return _ImageFallback(label: positionLabel);
    return Image.network(
      url!,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _ImageFallback(label: positionLabel),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: CircularProgressIndicator(color: NeuroFitUiTokens.accent),
        );
      },
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: NeuroFitUiTokens.surface,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.fitness_center_rounded,
                  size: 56, color: NeuroFitUiTokens.accent),
              const SizedBox(height: 8),
              Text(label,
                  style: const TextStyle(color: NeuroFitUiTokens.inkMuted)),
              const SizedBox(height: 4),
              const Text('Illustration unavailable · follow the steps below',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: NeuroFitUiTokens.inkSubtle)),
            ],
          ),
        ),
      );
}

class _PositionButton extends StatelessWidget {
  const _PositionButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => selected
      ? FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            backgroundColor: NeuroFitUiTokens.surfaceDark,
            foregroundColor: NeuroFitUiTokens.inkOnDark,
          ),
          child: Text(label),
        )
      : OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            foregroundColor: NeuroFitUiTokens.ink,
          ),
          child: Text(label),
        );
}

class _CapabilityBadge extends StatelessWidget {
  const _CapabilityBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: NeuroFitUiTokens.accentTint,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(label,
            style: const TextStyle(
              color: NeuroFitUiTokens.accentText,
              fontWeight: FontWeight.w700,
            )),
      );
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(icon, size: 16, color: NeuroFitUiTokens.inkMuted),
        label: Text(label),
        backgroundColor: NeuroFitUiTokens.surface,
        side: BorderSide.none,
      );
}

class _MuscleChip extends StatelessWidget {
  const _MuscleChip({required this.label, this.primary = false});
  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color:
              primary ? NeuroFitUiTokens.surfaceDark : NeuroFitUiTokens.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          primary ? 'Primary · $label' : label,
          style: TextStyle(
            color: primary
                ? NeuroFitUiTokens.inkOnDark
                : NeuroFitUiTokens.inkMuted,
            fontWeight: primary ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      );
}

class _InstructionStep extends StatelessWidget {
  const _InstructionStep({required this.number, required this.text});
  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: NeuroFitUiTokens.accentTint,
                shape: BoxShape.circle,
              ),
              child: Text('$number',
                  style: const TextStyle(
                    color: NeuroFitUiTokens.accentText,
                    fontWeight: FontWeight.w700,
                  )),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(text,
                    style: const TextStyle(
                        color: NeuroFitUiTokens.ink, height: 1.4)),
              ),
            ),
          ],
        ),
      );
}

class _EmptyInstructions extends StatelessWidget {
  const _EmptyInstructions();

  @override
  Widget build(BuildContext context) => const Text(
        'Instructions are not available for this catalog entry yet.',
        style: TextStyle(color: NeuroFitUiTokens.inkMuted),
      );
}
