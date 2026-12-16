import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/vision_coach_provider.dart';
import '../services/mediapipe_service.dart';
import '../training/training_store.dart';
import '../theme/neurofit_theme.dart';
import 'workout/youtube_tutorial_player.dart';
import '../widgets/wellness_disclaimer.dart';

class VisionCoachHud extends StatefulWidget {
  const VisionCoachHud(
      {super.key,
      this.exerciseName = 'Bodyweight Squats',
      this.targetReps = 12,
      this.sessionId,
      this.bottomOverlayPadding = 0});
  final String exerciseName;
  final int targetReps;
  final String? sessionId;
  final double bottomOverlayPadding;
  @override
  State<VisionCoachHud> createState() => _VisionCoachHudState();
}

class _VisionCoachHudState extends State<VisionCoachHud> {
  VisionCoachProvider? _provider;
  late String _exerciseName;
  bool _cameraInitializing = true;

  List<String> get _exerciseOptions {
    final names = ExerciseFormRuleRegistry.rulesByName.values
        .map((rule) => rule.exerciseName.trim())
        .toSet();
    return names.where((name) => name.isNotEmpty).toList()..sort();
  }

  Future<void> _openExercisePicker() async {
    var query = '';
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NeuroFitVisionHudTokens.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(NeuroFitUiRadius.lg)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final matches = _exerciseOptions
              .where((name) =>
                  name.toLowerCase().contains(query.trim().toLowerCase()))
              .toList(growable: false);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16,
                  16 + MediaQuery.viewInsetsOf(sheetContext).bottom),
              child: SizedBox(
                height: MediaQuery.sizeOf(sheetContext).height *
                    NeuroFitUiSpace.hudPickerHeightFactor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Choose an exercise',
                        style: TextStyle(
                            color: NeuroFitVisionHudTokens.text,
                            fontSize: NeuroFitUiSpace.hudPickerTitleSize,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: NeuroFitUiSpace.s3),
                    TextField(
                      autofocus: true,
                      onChanged: (value) => setSheetState(() => query = value),
                      style:
                          const TextStyle(color: NeuroFitVisionHudTokens.text),
                      decoration: InputDecoration(
                        hintText: 'Search all workout exercises',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: NeuroFitVisionHudTokens.surfaceElevated,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(NeuroFitUiRadius.sm)),
                      ),
                    ),
                    const SizedBox(height: NeuroFitUiSpace.s2),
                    Expanded(
                      child: matches.isEmpty
                          ? const Center(
                              child: Text('No matching exercise',
                                  style: TextStyle(
                                      color:
                                          NeuroFitVisionHudTokens.textMuted)))
                          : ListView.builder(
                              itemCount: matches.length,
                              itemBuilder: (context, index) {
                                final name = matches[index];
                                final rule =
                                    ExerciseFormRuleRegistry.forName(name);
                                final tier = switch (rule?.supportTier) {
                                  AnalysisSupportTier.fullLiveForm =>
                                    'AI Live Form',
                                  AnalysisSupportTier.tempoRepOnly =>
                                    'Rep & Tempo',
                                  AnalysisSupportTier.guidanceOnly ||
                                  null =>
                                    'Guidance Mode',
                                };
                                final view =
                                    switch (rule?.requiredCameraAngle) {
                                  RequiredCameraAngle.front => 'Front View',
                                  RequiredCameraAngle.side => 'Side View',
                                  RequiredCameraAngle.any || null => 'Any View',
                                };
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  title: Text(name,
                                      style: const TextStyle(
                                          color: NeuroFitVisionHudTokens.text)),
                                  subtitle: Text('$tier • $view',
                                      style: const TextStyle(
                                          color: NeuroFitVisionHudTokens
                                              .textMuted)),
                                  trailing: name == _exerciseName
                                      ? const Icon(Icons.check,
                                          color: NeuroFitVisionHudTokens.accent)
                                      : null,
                                  onTap: () => Navigator.pop(context, name),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (selected != null && mounted) {
      setState(() => _exerciseName = selected);
    }
  }

  bool get _hasLiveAnalysis {
    final tier = ExerciseFormRuleRegistry.forName(_exerciseName)?.supportTier;
    return tier == AnalysisSupportTier.fullLiveForm ||
        tier == AnalysisSupportTier.tempoRepOnly;
  }

  bool get _isHoldExercise =>
      ExerciseFormRuleRegistry.forName(_exerciseName)?.archetype ==
      MovementArchetype.isometricHold;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _provider = context.read<VisionCoachProvider>();
  }

  @override
  void initState() {
    super.initState();
    _exerciseName = widget.exerciseName;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeCamera();
      _loadReferenceExercises();
    });
  }

  Future<void> _initializeCamera() async {
    if (!mounted) return;
    setState(() => _cameraInitializing = true);
    try {
      await context.read<VisionCoachProvider>().initializeCamera();
    } finally {
      if (mounted) setState(() => _cameraInitializing = false);
    }
  }

  Future<void> _loadReferenceExercises() async {
    final records = await TrainingStore.loadExerciseCatalog();
    ExerciseFormRuleRegistry.registerReferenceCatalog(records);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final provider = _provider;
    if (provider == null) {
      super.dispose();
      return;
    }
    if (provider.isAnalyzing) provider.stopAnalysis();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final coach = context.watch<VisionCoachProvider>();
    coach.setHistoryContext(
      userId: TrainingStore.accountIdFor(auth.user?.id),
      sessionId: widget.sessionId,
    );
    final correction = coach.lastCorrection;
    final alert = correction != null && correction.severity != 'info';
    final controller = coach.cameraController;
    final rule = ExerciseFormRuleRegistry.forName(_exerciseName);
    final profile = coach.isAnalyzing
        ? PoseAnalyzer.cameraProfile(coach.poseLandmarks)
        : CameraProfile.unknown;
    final wrongView = (rule?.requiredCameraAngle == RequiredCameraAngle.side &&
            profile == CameraProfile.frontFacing) ||
        (rule?.requiredCameraAngle == RequiredCameraAngle.front &&
            profile == CameraProfile.sideProfile);
    final cameraViewWarning = wrongView
        ? rule!.requiredCameraAngle == RequiredCameraAngle.side
            ? 'Turn sideways to the camera for this movement.'
            : 'Face the camera for this movement.'
        : null;
    final guidanceCue = rule?.supportTier == AnalysisSupportTier.tempoRepOnly
        ? 'Rep and tempo tracking only; form is not graded. ${rule?.cameraAngleCue ?? ''}'
        : rule?.cameraAngleCue ??
            'Live checks are unavailable. Use the exercise guide.';
    final shownCorrection =
        rule?.supportTier == AnalysisSupportTier.tempoRepOnly &&
                correction?.issue == 'Exercise not analyzed'
            ? null
            : correction;
    final displayedCue = coach.cameraError ??
        cameraViewWarning ??
        (rule?.supportTier == AnalysisSupportTier.tempoRepOnly
            ? guidanceCue
            : shownCorrection?.correction ??
                (!_hasLiveAnalysis
                    ? guidanceCue
                    : coach.isAnalyzing
                        ? 'Keep your full body in frame'
                        : 'Position your body in frame'));
    final tierLabel = switch (rule?.supportTier) {
      AnalysisSupportTier.fullLiveForm => 'AI Live Form',
      AnalysisSupportTier.tempoRepOnly => 'Rep & Tempo',
      AnalysisSupportTier.guidanceOnly || null => 'Guidance Mode',
    };
    final viewLabel = switch (rule?.requiredCameraAngle) {
      RequiredCameraAngle.front => 'Front View',
      RequiredCameraAngle.side => 'Side View',
      RequiredCameraAngle.any || null => 'Any View',
    };
    return Scaffold(
      backgroundColor: NeuroFitVisionHudTokens.canvas,
      body: Stack(fit: StackFit.expand, children: [
        if (controller?.value.isInitialized == true)
          CameraPreview(controller!)
        else
          ColoredBox(
            color: NeuroFitVisionHudTokens.canvas,
            child: Center(
              child: _cameraInitializing
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                            color: NeuroFitVisionHudTokens.accent),
                        SizedBox(height: NeuroFitUiSpace.s3),
                        Text('Preparing camera…',
                            style: TextStyle(
                                color: NeuroFitVisionHudTokens.textMuted)),
                      ],
                    )
                  : Text(
                      coach.isAnalyzing
                          ? 'Camera preview unavailable'
                          : 'Camera ready when you are',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: NeuroFitVisionHudTokens.textMuted),
                    ),
            ),
          ),
        if (coach.isAnalyzing && coach.poseLandmarks.isNotEmpty)
          IgnorePointer(
              child: CustomPaint(
                  painter: PoseSkeletonPainter(coach.poseLandmarks,
                      color: alert
                          ? NeuroFitVisionHudTokens.alert
                          : NeuroFitVisionHudTokens.accent,
                      mirror: coach.mirrorPreview))),
        SafeArea(
            child: Padding(
          padding:
              EdgeInsets.fromLTRB(16, 16, 16, 16 + widget.bottomOverlayPadding),
          child: Column(children: [
            _HudPill(
                child: Row(children: [
              IconButton(
                  tooltip: 'Back from Vision Coach',
                  onPressed: () => Navigator.maybePop(context),
                  constraints: const BoxConstraints(
                    minWidth: NeuroFitUiSpace.touchTarget,
                    minHeight: NeuroFitUiSpace.touchTarget,
                  ),
                  icon: const Icon(Icons.arrow_back,
                      color: NeuroFitVisionHudTokens.text)),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('AI VISION COACH',
                        style: TextStyle(
                            fontSize: NeuroFitUiSpace.hudMicroLabelSize,
                            letterSpacing:
                                NeuroFitUiSpace.hudMicroLabelTracking,
                            color: NeuroFitVisionHudTokens.accent)),
                    Text(_exerciseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: NeuroFitVisionHudTokens.text,
                            fontWeight: FontWeight.w700)),
                  ])),
              Text(
                  _isHoldExercise &&
                          rule?.supportTier == AnalysisSupportTier.fullLiveForm
                      ? _formatDuration(coach.holdDuration)
                      : rule?.supportTier == AnalysisSupportTier.guidanceOnly
                          ? '--'
                          : '${coach.repetitionCount.toString().padLeft(2, '0')} / ${widget.targetReps}',
                  style: const TextStyle(
                      fontSize: NeuroFitUiSpace.hudRepCounterSize,
                      fontWeight: FontWeight.w500,
                      color: NeuroFitVisionHudTokens.accent,
                      fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: NeuroFitUiSpace.s3),
            ])),
            Padding(
              padding: const EdgeInsets.only(top: NeuroFitUiSpace.s2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _CapabilityBadge(label: tierLabel),
                  const SizedBox(width: NeuroFitUiSpace.s2),
                  _CapabilityBadge(label: viewLabel),
                ],
              ),
            ),
            if (!coach.isAnalyzing)
              Padding(
                padding: const EdgeInsets.only(top: NeuroFitUiSpace.s3),
                child: _HudPill(
                    child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: NeuroFitUiSpace.s4),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openExercisePicker,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: NeuroFitVisionHudTokens.accent,
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(
                            color: NeuroFitVisionHudTokens.border),
                      ),
                      icon: const Icon(Icons.search),
                      label: Text(_exerciseName,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                )),
              ),
            const Spacer(),
            const WellnessDisclaimer(),
            _HudPill(
                child: Padding(
                    padding: const EdgeInsets.all(NeuroFitUiSpace.s4),
                    child: Column(children: [
                      Text(displayedCue,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: NeuroFitUiSpace.hudCueTextSize,
                              fontWeight: FontWeight.w700,
                              color: alert
                                  ? NeuroFitVisionHudTokens.alert
                                  : NeuroFitVisionHudTokens.accent)),
                      if (coach.cameraError != null) ...[
                        const SizedBox(height: NeuroFitUiSpace.s2),
                        TextButton.icon(
                          onPressed:
                              _cameraInitializing ? null : _initializeCamera,
                          style: TextButton.styleFrom(
                            foregroundColor: NeuroFitVisionHudTokens.accent,
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(_cameraInitializing
                              ? 'Retrying camera…'
                              : 'Retry camera'),
                        ),
                      ],
                      if (rule?.supportTier ==
                              AnalysisSupportTier.guidanceOnly &&
                          rule!.guidanceTips.isNotEmpty) ...[
                        const SizedBox(height: NeuroFitUiSpace.s2),
                        for (final tip in rule.guidanceTips.take(3))
                          Padding(
                            padding:
                                const EdgeInsets.only(top: NeuroFitUiSpace.s1),
                            child: Text('• $tip',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize:
                                        NeuroFitUiSpace.hudGuidanceTipSize,
                                    color: NeuroFitVisionHudTokens.textMuted)),
                          ),
                      ],
                      const SizedBox(height: NeuroFitUiSpace.s3),
                      if (coach.tutorialExerciseName == _exerciseName &&
                          coach.currentTutorial?['videoId'] != null)
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => YoutubeTutorialPlayer(
                                      videoId:
                                          coach.currentTutorial!['videoId']!,
                                      title: coach.currentTutorial!['title'] ??
                                          'Form tutorial'))),
                          style: TextButton.styleFrom(
                            foregroundColor: NeuroFitVisionHudTokens.accent,
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.play_circle_outline),
                          label: const Text('Watch form tutorial'),
                        ),
                      if (rule?.supportTier ==
                              AnalysisSupportTier.guidanceOnly &&
                          !(coach.tutorialExerciseName == _exerciseName &&
                              coach.currentTutorial?['videoId'] != null))
                        TextButton.icon(
                          onPressed: coach.isTutorialLoading &&
                                  coach.tutorialExerciseName == _exerciseName
                              ? null
                              : () => coach.loadExerciseTutorial(_exerciseName),
                          style: TextButton.styleFrom(
                            foregroundColor: NeuroFitVisionHudTokens.accent,
                            minimumSize: const Size(48, 48),
                          ),
                          icon: Icon(coach.isTutorialLoading &&
                                  coach.tutorialExerciseName == _exerciseName
                              ? Icons.hourglass_top
                              : Icons.play_circle_outline),
                          label: Text(coach.isTutorialLoading &&
                                  coach.tutorialExerciseName == _exerciseName
                              ? 'Finding demo…'
                              : coach.tutorialExerciseName == _exerciseName &&
                                      coach.currentTutorial != null
                                  ? 'Retry demo search'
                                  : 'Find demo video'),
                        ),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: coach.cameraError != null ||
                                    !coach.isCameraReady ||
                                    (!coach.isAnalyzing && !_hasLiveAnalysis)
                                ? null
                                : () {
                                    if (coach.isAnalyzing) {
                                      coach.stopAnalysis();
                                    } else {
                                      coach.startAnalysis(
                                          exerciseName: _exerciseName);
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: NeuroFitVisionHudTokens.accent,
                              foregroundColor: NeuroFitUiTokens.ink,
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: Text(coach.isAnalyzing
                                ? 'Stop form check'
                                : rule?.supportTier ==
                                        AnalysisSupportTier.guidanceOnly
                                    ? 'Camera guidance unavailable'
                                    : 'Start form check'),
                          )),
                    ]))),
          ]),
        )),
      ]),
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
        child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: NeuroFitUiSpace.hudBackdropBlur,
              sigmaY: NeuroFitUiSpace.hudBackdropBlur,
            ),
            child: Container(
                decoration: BoxDecoration(
                  color: NeuroFitVisionHudTokens.surface,
                  borderRadius: BorderRadius.circular(NeuroFitUiRadius.lg),
                  border: Border.all(color: NeuroFitVisionHudTokens.border),
                ),
                child: child)),
      );
}

class _CapabilityBadge extends StatelessWidget {
  const _CapabilityBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: NeuroFitVisionHudTokens.surfaceElevated,
          border: Border.all(color: NeuroFitVisionHudTokens.border),
          borderRadius: BorderRadius.circular(NeuroFitUiRadius.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: NeuroFitUiSpace.s3, vertical: NeuroFitUiSpace.s1),
          child: Text(label,
              style: const TextStyle(
                  fontSize: NeuroFitUiSpace.hudCapabilityBadgeSize,
                  letterSpacing: NeuroFitUiSpace.hudCapabilityBadgeTracking,
                  color: NeuroFitVisionHudTokens.textMuted)),
        ),
      );
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class PoseSkeletonPainter extends CustomPainter {
  const PoseSkeletonPainter(this.landmarks,
      {required this.color, this.mirror = false});
  final List<PoseLandmark> landmarks;
  final Color color;
  final bool mirror;
  static const segments = <(int, int)>[
    (11, 12),
    (11, 13),
    (13, 15),
    (12, 14),
    (14, 16),
    (11, 23),
    (12, 24),
    (23, 24),
    (23, 25),
    (25, 27),
    (24, 26),
    (26, 28),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.length < 29) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    Offset point(int i) => Offset(
        PoseAnalyzer.previewX(landmarks[i].x, mirror: mirror) * size.width,
        landmarks[i].y * size.height);
    for (final (a, b) in segments) {
      if (landmarks[a].visibility >= PoseAnalyzer.minimumVisibility &&
          landmarks[b].visibility >= PoseAnalyzer.minimumVisibility) {
        canvas.drawLine(point(a), point(b), paint);
      }
    }
    for (final i in {
      for (final (a, b) in segments) ...[a, b]
    }) {
      if (landmarks[i].visibility >= PoseAnalyzer.minimumVisibility) {
        canvas.drawCircle(point(i), 3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PoseSkeletonPainter oldDelegate) =>
      oldDelegate.landmarks != landmarks ||
      oldDelegate.color != color ||
      oldDelegate.mirror != mirror;
}
