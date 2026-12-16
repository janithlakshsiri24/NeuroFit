import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/services/pose_analysis.dart';

PoseLandmark _point(double x, double y,
        {double z = 0, double visibility = 1}) =>
    PoseLandmark(x: x, y: y, z: z, visibility: visibility);

List<PoseLandmark> _pose([Map<int, PoseLandmark> overrides = const {}]) =>
    List<PoseLandmark>.generate(
      33,
      (index) => overrides[index] ?? _point(.5, .5),
      growable: false,
    );

List<PoseLandmark> _anglePose(
  int a,
  int b,
  int c,
  double degrees, {
  double scale = .25,
}) {
  final radians = degrees * pi / 180;
  const bx = .5;
  const by = .5;
  return _pose({
    a: _point(bx, by - scale),
    b: _point(bx, by),
    c: _point(bx + scale * sin(radians), by - scale * cos(radians)),
  });
}

List<PoseLandmark> _calfPose({required bool raised, double scale = 1}) =>
    _pose({
      PoseAnalyzer.leftHip: _point(.4, .2),
      PoseAnalyzer.rightHip: _point(.6, .2),
      PoseAnalyzer.leftAnkle: _point(.4, .8 - (raised ? .05 : 0) * scale),
      PoseAnalyzer.rightAnkle: _point(.6, .8 - (raised ? .05 : 0) * scale),
    });

List<PoseLandmark> _jumpingJackPose({required bool open}) => _pose({
      PoseAnalyzer.leftShoulder: _point(.45, .2),
      PoseAnalyzer.rightShoulder: _point(.55, .2),
      PoseAnalyzer.leftWrist: _point(open ? .2 : .4, open ? .02 : .18),
      PoseAnalyzer.rightWrist: _point(open ? .8 : .6, open ? .02 : .18),
      PoseAnalyzer.leftAnkle: _point(open ? .2 : .47, .8),
      PoseAnalyzer.rightAnkle: _point(open ? .8 : .53, .8),
    });

List<PoseLandmark> _noisy(List<PoseLandmark> input, Random random) => input
    .map((p) => PoseLandmark(
          x: p.x + (random.nextDouble() - .5) * .003,
          y: p.y + (random.nextDouble() - .5) * .003,
          z: p.z,
          visibility: p.visibility,
        ))
    .toList(growable: false);

void main() {
  group('multi-rep validation', () {
    final cases = <String, List<List<PoseLandmark>>>{
      'Squat': [
        _anglePose(23, 25, 27, 170),
        _anglePose(23, 25, 27, 90),
        _anglePose(23, 25, 27, 170),
      ],
      'Push-Up': [
        _anglePose(11, 13, 15, 170),
        _anglePose(11, 13, 15, 90),
        _anglePose(11, 13, 15, 170),
      ],
      'Bent-Over Row': [
        _anglePose(11, 13, 15, 90),
        _anglePose(11, 13, 15, 170),
      ],
      'Calf Raise': [
        _calfPose(raised: false),
        _calfPose(raised: true),
        _calfPose(raised: false),
      ],
      'Jumping Jacks': [
        _jumpingJackPose(open: false),
        _jumpingJackPose(open: true),
        _jumpingJackPose(open: false),
      ],
    };

    for (final entry in cases.entries) {
      test(
          '${entry.key}: counts 10 full cycles with no repeated-phase duplicates',
          () {
        final counter = RepCounter();
        final frames = entry.value;
        for (var rep = 0; rep < 10; rep++) {
          for (final frame in frames) {
            counter.update(entry.key, frame);
          }
          // Repeating the terminal pose must not create another repetition.
          counter.update(entry.key, frames.last);
        }
        expect(counter.count, 10);
      });
    }

    test('joint-angle reps remain stable with jitter and camera scale changes',
        () {
      for (final scale in [.12, .36]) {
        final counter = RepCounter();
        final smoother = LandmarkSmoother();
        final random = Random(41);
        final up = _anglePose(23, 25, 27, 170, scale: scale);
        final down = _anglePose(23, 25, 27, 90, scale: scale);
        for (var rep = 0; rep < 10; rep++) {
          for (var frame = 0; frame < 4; frame++) {
            counter.update('Squat', smoother.smooth(_noisy(down, random)));
          }
          for (var frame = 0; frame < 6; frame++) {
            counter.update('Squat', smoother.smooth(_noisy(up, random)));
          }
        }
        expect(counter.count, 10, reason: 'torso/limb scale $scale');
      }
    });

    test(
        'squat depth cue remains the same with scale and small landmark jitter',
        () {
      final random = Random(13);
      for (final scale in [1.0, .55]) {
        final base = _pose({
          PoseAnalyzer.leftShoulder: _point(.653, .221),
          PoseAnalyzer.leftHip: _point(.5, .35),
          PoseAnalyzer.leftKnee: _point(.5, .6),
          PoseAnalyzer.leftAnkle: _point(.75, .6),
          PoseAnalyzer.rightShoulder: _point(.5, .2, visibility: 0),
          PoseAnalyzer.rightHip: _point(.6, .35, visibility: 0),
          PoseAnalyzer.rightKnee: _point(.6, .6, visibility: 0),
          PoseAnalyzer.rightAnkle: _point(.75, .6, visibility: 0),
        });
        final scaled = base
            .map((p) => _point(
                  .5 + (p.x - .5) * scale,
                  .45 + (p.y - .45) * scale,
                  visibility: p.visibility,
                ))
            .toList(growable: false);
        for (var i = 0; i < 12; i++) {
          final result =
              PoseAnalyzer.evaluateForm('Squat', _noisy(scaled, random));
          expect(result?.issue, 'Squat depth', reason: 'scale $scale frame $i');
        }
      }
    });
  });

  group('isometric hold timing and form', () {
    List<PoseLandmark> wallSit(double kneeAngle) =>
        _anglePose(23, 25, 27, kneeAngle);

    List<PoseLandmark> plank({required bool sag}) => _pose({
          PoseAnalyzer.leftShoulder: _point(.2, .5),
          PoseAnalyzer.leftHip: _point(.5, sag ? .61 : .5),
          PoseAnalyzer.leftAnkle: _point(.8, .5),
        });

    for (final exercise in ['Plank', 'Wall Sit']) {
      test('$exercise alignment gates hold time and resumes without gap credit',
          () {
        final tracker = HoldTracker();
        final start = DateTime.utc(2026, 1, 1);
        final goodPose = exercise == 'Plank' ? plank(sag: false) : wallSit(90);
        final badPose = exercise == 'Plank' ? plank(sag: true) : wallSit(125);
        Duration feed(List<PoseLandmark> landmarks, DateTime at) {
          final correction = PoseAnalyzer.evaluateForm(exercise, landmarks);
          return tracker.update(
            aligned: correction?.issue == 'Form looks good',
            at: at,
          );
        }

        expect(feed(goodPose, start), Duration.zero);
        expect(feed(goodPose, start.add(const Duration(milliseconds: 500))),
            const Duration(milliseconds: 500));
        expect(feed(goodPose, start.add(const Duration(seconds: 1))),
            const Duration(seconds: 1));
        expect(
            PoseAnalyzer.evaluateForm(exercise, badPose)?.severity, 'warning');
        expect(feed(badPose, start.add(const Duration(seconds: 2))),
            const Duration(seconds: 1));
        expect(feed(goodPose, start.add(const Duration(seconds: 20))),
            const Duration(seconds: 1));
        expect(feed(goodPose, start.add(const Duration(milliseconds: 20500))),
            const Duration(milliseconds: 1500));
      });
    }
  });

  group('camera angle and occlusion safeguards', () {
    test(
        'registry exposes front-view rep tracking and side-view row form checks',
        () {
      final jumpingJacks = ExerciseFormRuleRegistry.forName('Jumping Jacks');
      expect(jumpingJacks?.supportTier, AnalysisSupportTier.tempoRepOnly);
      expect(jumpingJacks?.requiredCameraAngle, RequiredCameraAngle.front);
      expect(
          ExerciseFormRuleRegistry.forName('Two-Arm Dumbbell Bent-Over Row')
              ?.requiredCameraAngle,
          RequiredCameraAngle.side);
    });

    test('profile detector distinguishes front and side silhouettes', () {
      final front = _pose({
        11: _point(.32, .2),
        12: _point(.68, .2),
        23: _point(.36, .5),
        24: _point(.64, .5),
      });
      final side = _pose({
        11: _point(.48, .2, z: -.08),
        12: _point(.52, .2, z: .08),
        23: _point(.49, .5, z: -.08),
        24: _point(.51, .5, z: .08),
      });
      expect(PoseAnalyzer.cameraProfile(front), CameraProfile.frontFacing);
      expect(PoseAnalyzer.cameraProfile(side), CameraProfile.sideProfile);
    });

    test(
        'low visibility blocks a cycle; the required 0.65 boundary is accepted',
        () {
      final counter = RepCounter();
      final open = _jumpingJackPose(open: true);
      final closed = _jumpingJackPose(open: false);
      final obscured = List<PoseLandmark>.from(open)
        ..[PoseAnalyzer.leftWrist] = _point(.2, .02, visibility: .64);
      counter.update('Jumping Jacks', obscured);
      counter.update('Jumping Jacks', closed);
      expect(counter.count, 0);

      final visibleAtBoundary = List<PoseLandmark>.from(open)
        ..[PoseAnalyzer.leftWrist] = _point(.2, .02, visibility: .65);
      counter.update('Jumping Jacks', visibleAtBoundary);
      counter.update('Jumping Jacks', closed);
      expect(counter.count, 1);
    });
  });
}
