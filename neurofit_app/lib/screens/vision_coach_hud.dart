import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/vision_coach_provider.dart';
import '../services/mediapipe_service.dart';
import '../services/workout_catalog_service.dart';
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

  List<String> get _exerciseOptions {
    final names = <String>{
      for (final category in WorkoutCatalogService.categories)
        for (final plan in category.plans)
          for (final exercise in plan.exercises)
            exercise.name.trim(),
    };
    // These are also offered by the adaptive/home plans and the current rule
    // engine understands their movement families.
    names.addAll(const [
      'Squat',
      'Push-up',
      'Plank',
      'Lunge',
      'Bodyweight Squats',
      'Forward Lunges',
      'Mountain Climbers',
    ]);
    return names.where((name) => name.isNotEmpty).toList()..sort();
  }

  bool get _hasLiveAnalysis {
    final name = _exerciseName.toLowerCase();
    return name.contains('squat') ||
        name.contains('push') ||
        name.contains('plank') ||
        name.contains('lunge');
  }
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
      if (mounted) context.read<VisionCoachProvider>().initializeCamera();
    });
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
    return Scaffold(
      backgroundColor: NeuroFitTokens.canvas,
      body: Stack(fit: StackFit.expand, children: [
        if (controller?.value.isInitialized == true)
          CameraPreview(controller!)
        else
          Center(
              child: Text(coach.cameraError ?? 'Preparing camera…',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: NeuroFitTokens.textSecondary))),
        if (coach.isAnalyzing && coach.poseLandmarks.isNotEmpty)
          IgnorePointer(
              child: CustomPaint(
                  painter: PoseSkeletonPainter(coach.poseLandmarks,
                      color: alert ? NeuroFitTokens.alert : NeuroFitTokens.cyan,
                      mirror: coach.mirrorPreview))),
        SafeArea(
            child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + widget.bottomOverlayPadding),
          child: Column(children: [
            _HudPill(
                child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.arrow_back,
                      color: NeuroFitTokens.textPrimary)),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('AI VISION COACH',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            color: NeuroFitTokens.cyan)),
                    Text(_exerciseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ])),
              Text(
                  '${coach.repetitionCount.toString().padLeft(2, '0')} / ${widget.targetReps}',
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: 12),
            ])),
            if (!coach.isAnalyzing)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _HudPill(
                    child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DropdownButton<String>(
                    value: _exerciseName,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    items: _exerciseOptions
                        .map((name) =>
                            DropdownMenuItem(value: name, child: Text(name)))
                        .toList(),
                    onChanged: (name) {
                      if (name != null) setState(() => _exerciseName = name);
                    },
                  ),
                )),
              ),
            const Spacer(),
            const WellnessDisclaimer(),
            _HudPill(
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      Text(
                          coach.cameraError ??
                          correction?.correction ??
                              (!_hasLiveAnalysis
                                  ? 'Live form checks are not available for this exercise yet. Use the exercise guide and form tips.'
                                  :
                              (coach.isAnalyzing
                                  ? 'Keep your full body in frame'
                                  : 'Position your body in frame')),
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: alert
                                  ? NeuroFitTokens.alert
                                  : NeuroFitTokens.textPrimary)),
                      const SizedBox(height: 12),
                      if (coach.currentTutorial?['videoId'] != null)
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => YoutubeTutorialPlayer(
                                      videoId:
                                          coach.currentTutorial!['videoId']!,
                                      title: coach.currentTutorial!['title'] ??
                                          'Form tutorial'))),
                          icon: const Icon(Icons.play_circle_outline),
                          label: const Text('Watch form tutorial'),
                        ),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: !coach.isCameraReady ||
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
                            child: Text(coach.isAnalyzing
                                ? 'Stop form check'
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
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
                decoration: BoxDecoration(
                  color: NeuroFitTokens.card.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: NeuroFitTokens.borderTop.withValues(alpha: .8)),
                ),
                child: child)),
      );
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
