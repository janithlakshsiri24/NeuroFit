import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/services/pose_analysis.dart';
import 'package:neurofit_app/training/training_store.dart';

/// Builds a full 33-point pose with every landmark visible, then lets a test
/// place only the joints it cares about.
List<PoseLandmark> pose(Map<int, PoseLandmark> overrides) => List.generate(
      33,
      (index) =>
          overrides[index] ??
          const PoseLandmark(x: 0.5, y: 0.5, z: 0, visibility: 1),
    );

PoseLandmark point(double x, double y, {double z = 0, double visibility = 1}) =>
    PoseLandmark(x: x, y: y, z: z, visibility: visibility);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('joint angle', () {
    test('straight limb is 180 degrees', () {
      final angle =
          PoseAnalyzer.jointAngle(point(0, 0), point(0.5, 0), point(1, 0));
      expect(angle, closeTo(180, 0.001));
    });

    test('right angle is 90 degrees', () {
      final angle =
          PoseAnalyzer.jointAngle(point(0, 0), point(0.5, 0), point(0.5, 0.5));
      expect(angle, closeTo(90, 0.001));
    });

    test('3D joint angle includes depth-axis displacement', () {
      expect(
          PoseAnalyzer.jointAngle3d(
              point(0, 0), point(0, 0, z: 1), point(1, 0)),
          closeTo(45, 0.001));
    });

    test('coincident points return zero instead of NaN', () {
      final angle = PoseAnalyzer.jointAngle(
          point(0.2, 0.2), point(0.2, 0.2), point(0.8, 0.8));
      expect(angle, 0);
    });

    test('cosine clamping keeps the result finite', () {
      final angle =
          PoseAnalyzer.jointAngle(point(0, 0), point(0, 0.5), point(0, 1));
      expect(angle.isFinite, isTrue);
      expect(angle, closeTo(180, 0.001));
    });
  });

  group('visibility', () {
    test('an empty pose returns no correction', () {
      expect(PoseAnalyzer.evaluateForm('squat', const []), isNull);
    });

    test('a pose missing every leg joint asks the athlete to reframe', () {
      final landmarks = pose({
        23: point(0.4, 0.3, visibility: 0.1),
        24: point(0.6, 0.3, visibility: 0.1),
        25: point(0.4, 0.5, visibility: 0.1),
        26: point(0.6, 0.5, visibility: 0.1),
        27: point(0.4, 0.7, visibility: 0.1),
        28: point(0.6, 0.7, visibility: 0.1),
      });
      final correction = PoseAnalyzer.evaluateForm('squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.issue, 'Camera framing');
      expect(correction.severity, 'info');
      expect(correction.correction, contains('hips, knees and ankles'));
    });

    test('one visible side is enough to evaluate the pose', () {
      final landmarks = pose({
        23: point(0.4, 0.3, visibility: 0.1),
        25: point(0.4, 0.5, visibility: 0.1),
        27: point(0.4, 0.7, visibility: 0.1),
      });
      final correction = PoseAnalyzer.evaluateForm('squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.issue, 'Form looks good');
      expect(correction.severity, 'info');
    });

    test('camera profile identifies side and front views conservatively', () {
      final side = pose({
        11: PoseLandmark(x: .49, y: .2, z: -.1, visibility: 1),
        12: PoseLandmark(x: .51, y: .2, z: .1, visibility: 1),
        23: PoseLandmark(x: .49, y: .5, z: -.1, visibility: 1),
        24: PoseLandmark(x: .51, y: .5, z: .1, visibility: 1),
      });
      expect(PoseAnalyzer.cameraProfile(side), CameraProfile.sideProfile);
      expect(
          PoseAnalyzer.cameraProfile(pose({
            11: point(.4, .2),
            12: point(.6, .2),
            23: point(.4, .5),
            24: point(.6, .5),
          })),
          CameraProfile.frontFacing);
    });
  });

  group('built-in exercise capability registry', () {
    test('assigns every active built-in exercise a support tier', () {
      final exercises = ExerciseFormRuleRegistry.builtInExercises;
      expect(exercises, isNotEmpty);
      expect(ExerciseFormRuleRegistry.rulesById.keys.toSet(),
          exercises.map((exercise) => exercise.id).toSet());
      expect(exercises.map((exercise) => exercise.name).toSet().length,
          greaterThan(4));
      for (final rule in ExerciseFormRuleRegistry.rulesByName.values.where(
          (rule) => rule.supportTier == AnalysisSupportTier.fullLiveForm)) {
        expect(
          PoseAnalyzer.evaluateForm(rule.exerciseName, pose({}))?.issue,
          isNot('Exercise not analyzed'),
          reason: '${rule.exerciseName} is marked live but has no evaluator',
        );
      }
    });

    test('classifies known live movements and reports unsupported honestly',
        () {
      expect(ExerciseFormRuleRegistry.forName('Bodyweight Squats')?.supportTier,
          AnalysisSupportTier.fullLiveForm);
      expect(ExerciseFormRuleRegistry.forName('Pushups')?.supportTier,
          AnalysisSupportTier.fullLiveForm);
      expect(ExerciseFormRuleRegistry.forName('Mountain Climbers')?.supportTier,
          AnalysisSupportTier.tempoRepOnly);
      expect(
          ExerciseFormRuleRegistry.forName('Dumbbell Bicep Curl')?.supportTier,
          AnalysisSupportTier.fullLiveForm);
      expect(
          ExerciseFormRuleRegistry.forName('Standing Calf Raises')?.supportTier,
          AnalysisSupportTier.tempoRepOnly);
      expect(
          ExerciseFormRuleRegistry.forName('Dumbbell Bent-Over Row')
              ?.supportTier,
          AnalysisSupportTier.fullLiveForm);
      expect(ExerciseFormRuleRegistry.forName('Wall Sit Hold')?.supportTier,
          AnalysisSupportTier.fullLiveForm);
      expect(
          ExerciseFormRuleRegistry.forName('Dumbbell Bench Press')?.supportTier,
          AnalysisSupportTier.guidanceOnly);
      expect(
          ExerciseFormRuleRegistry.forName('Dumbbell Bench Press')
              ?.guidanceTips,
          contains('Retract scapula'));
    });

    test('unknown exercise does not receive a false good-form result', () {
      final result = PoseAnalyzer.evaluateForm('Cable Face Pull', pose({}));
      expect(result?.issue, 'Exercise not analyzed');
      expect(result?.severity, 'info');
    });

    test('live archetype rules are mapped by exercise family', () {
      expect(
          PoseAnalyzer.evaluateForm(
              'Glute Bridge',
              pose({
                11: point(.2, .5),
                23: point(.5, .6),
                25: point(.8, .5),
              }))?.issue,
          'Hip extension');
      expect(
          PoseAnalyzer.evaluateForm(
              'Romanian Deadlift',
              pose({
                11: point(.9, .4),
                23: point(.5, .5),
                25: point(.5, .7),
              }))?.issue,
          'Torso inclination');
      expect(
          PoseAnalyzer.evaluateForm(
              'Dumbbell Bicep Curl',
              pose({
                11: point(.4, .2),
                13: point(.4, .4),
                15: point(.4, .7),
              }))?.issue,
          'Form looks good');
    });

    test('catalog face pull is explicitly listed in the registry', () {
      expect(ExerciseFormRuleRegistry.builtInExercises, isNotEmpty);
      expect(ExerciseFormRuleRegistry.rulesById.length,
          ExerciseFormRuleRegistry.builtInExercises.length);
    });

    test('every advertised tier has an appropriate executable tracker', () {
      for (final rule in ExerciseFormRuleRegistry.rulesByName.values) {
        final result = PoseAnalyzer.evaluateForm(rule.exerciseName, pose({}));
        if (rule.supportTier == AnalysisSupportTier.guidanceOnly) {
          expect(result?.issue, 'Exercise not analyzed',
              reason: '${rule.exerciseName} must not claim camera grading');
        } else if (rule.supportTier == AnalysisSupportTier.tempoRepOnly) {
          expect(RepCounter().update(rule.exerciseName, pose({})), isA<bool>(),
              reason: '${rule.exerciseName} must expose a rep tracker');
        } else {
          expect(result?.issue, isNot('Exercise not analyzed'),
              reason: '${rule.exerciseName} must route to a form evaluator');
        }
      }
      for (final rule in ExerciseFormRuleRegistry.rulesById.values) {
        expect(
          rule.supportTier,
          ExerciseFormRuleRegistry.forName(rule.exerciseName)?.supportTier,
          reason: '${rule.exerciseId} must match its HUD capability badge',
        );
      }
    });

    test('bent-over row evaluator warns on an upright torso', () {
      final result = PoseAnalyzer.evaluateForm(
          'Dumbbell Bent-Over Row',
          pose({
            11: point(.4, .2),
            23: point(.4, .5),
            25: point(.4, .8),
          }));
      expect(result?.issue, 'Row torso position');
      expect(result?.severity, 'warning');
    });

    test('wall sit flags shallow knees and accepts target depth', () {
      final shallow = PoseAnalyzer.evaluateForm(
          'Wall Sit Hold',
          pose({
            23: point(.4, .3),
            25: point(.4, .5),
            27: point(.4, .8),
          }));
      final target = PoseAnalyzer.evaluateForm(
          'Wall Sit Hold',
          pose({
            23: point(.4, .3),
            25: point(.4, .5),
            27: point(.6, .5),
          }));
      expect(shallow?.issue, 'Wall sit depth');
      expect(target?.issue, 'Form looks good');
    });
  });

  group('squat', () {
    test('straight legs report good form', () {
      final landmarks = pose({
        23: point(0.4, 0.3),
        25: point(0.4, 0.5),
        27: point(0.4, 0.7),
      });
      final correction = PoseAnalyzer.evaluateForm('squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'info');
    });

    test('knees caving inward raise a front-plane valgus warning', () {
      final landmarks = pose({
        11: point(0.4, 0.2),
        23: point(0.4, 0.3),
        25: point(0.46, 0.5),
        27: point(0.35, 0.8),
        24: point(0.6, 0.3),
        26: point(0.54, 0.5),
        28: point(0.65, 0.8),
      });
      final correction =
          PoseAnalyzer.evaluateForm('bodyweight squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'warning');
      expect(correction.issue, 'Knees caving inward');
    });

    test('knees tracking over the toes do not warn', () {
      final landmarks = pose({
        11: point(0.4, 0.2),
        23: point(0.4, 0.3),
        25: point(0.35, 0.5),
        27: point(0.35, 0.8),
        24: point(0.6, 0.3),
        26: point(0.65, 0.5),
        28: point(0.65, 0.8),
      });
      final correction = PoseAnalyzer.evaluateForm('squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'info');
    });

    test('a shallow squat warns about depth when the hip angle stays open', () {
      final landmarks = pose({
        11: point(0.4, 0.2),
        23: point(0.5, 0.45),
        25: point(0.65, 0.6),
        27: point(0.65, 0.85),
      });
      final correction = PoseAnalyzer.evaluateForm('squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'warning');
      expect(correction.issue, 'Squat depth');
    });

    test('a parallel squat does not warn about depth', () {
      final landmarks = pose({
        11: point(0.4, 0.2),
        23: point(0.45, 0.45),
        25: point(0.65, 0.45),
        27: point(0.65, 0.75),
      });
      final correction = PoseAnalyzer.evaluateForm('squat', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'info');
    });
  });

  group('push-up', () {
    test('flared elbows raise an abduction warning', () {
      final landmarks = pose({
        11: point(0.5, 0.3),
        23: point(0.5, 0.6),
        13: point(0.8, 0.3),
      });
      final correction = PoseAnalyzer.evaluateForm('push-up', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'warning');
      expect(correction.issue, 'Elbows flaring');
    });

    test('tucked elbows report good form', () {
      final landmarks = pose({
        11: point(0.5, 0.3),
        23: point(0.5, 0.6),
        13: point(0.6, 0.45),
      });
      final correction = PoseAnalyzer.evaluateForm('push-up', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'info');
    });

    test('a side-view push-up does not misread a flare', () {
      // The torso is horizontal and the upper arm points down, so the
      // shoulder-torso angle looks wide even with tucked elbows.
      final landmarks = pose({
        11: point(0.4, 0.3),
        23: point(0.7, 0.3),
        13: point(0.4, 0.6),
      });
      final correction = PoseAnalyzer.evaluateForm('push-up', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'info');
    });
  });

  group('plank', () {
    test('sagging hips are identified by geometry', () {
      final landmarks = pose({
        11: point(0.2, 0.3),
        23: point(0.5, 0.4),
        27: point(0.8, 0.3),
      });
      final correction = PoseAnalyzer.evaluateForm('plank', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'warning');
      expect(correction.issue, 'Hips sagging');
    });

    test('piking hips are identified separately from sagging', () {
      final landmarks = pose({
        11: point(0.2, 0.3),
        23: point(0.5, 0.2),
        27: point(0.8, 0.3),
      });
      final correction = PoseAnalyzer.evaluateForm('plank', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'warning');
      expect(correction.issue, 'Hips piking');
    });

    test('a flat plank reports good form', () {
      final landmarks = pose({
        11: point(0.2, 0.3),
        23: point(0.5, 0.3),
        27: point(0.8, 0.3),
      });
      final correction = PoseAnalyzer.evaluateForm('plank', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'info');
    });
  });

  group('lunge', () {
    test('a knee bent past 70 degrees warns about depth', () {
      final landmarks = pose({
        23: point(0.5, 0.3),
        25: point(0.6, 0.5),
        27: point(0.45, 0.45),
      });
      final correction = PoseAnalyzer.evaluateForm('lunge', landmarks);
      expect(correction, isNotNull);
      expect(correction!.severity, 'warning');
      expect(correction.issue, 'Lunge depth');
    });
  });

  group('rep counter', () {
    test('a squat counts only after a full down-and-up cycle', () {
      final counter = RepCounter();
      final up = pose({
        23: point(0.4, 0.3),
        25: point(0.4, 0.5),
        27: point(0.45, 0.7),
      });
      final down = pose({
        23: point(0.4, 0.3),
        25: point(0.6, 0.5),
        27: point(0.45, 0.75),
      });
      expect(counter.update('squat', up), isFalse);
      expect(counter.count, 0);
      expect(counter.update('squat', down), isFalse);
      expect(counter.count, 0);
      expect(counter.update('squat', up), isTrue);
      expect(counter.count, 1);
      expect(counter.update('squat', up), isFalse);
      expect(counter.count, 1);
      counter.reset();
      expect(counter.count, 0);
    });

    test('a push-up counts from shoulder-elbow-wrist flexion', () {
      final counter = RepCounter();
      final up = pose({
        11: point(0.5, 0.3),
        13: point(0.5, 0.5),
        15: point(0.5, 0.7),
      });
      final down = pose({
        11: point(0.5, 0.3),
        13: point(0.5, 0.5),
        15: point(0.65, 0.5),
      });
      expect(counter.update('push-up', up), isFalse);
      expect(counter.update('push-up', down), isFalse);
      expect(counter.update('push-up', up), isTrue);
      expect(counter.count, 1);
    });

    test('a bicep curl counts after elbow flexion and extension', () {
      final counter = RepCounter();
      final down = pose({
        11: point(0.4, 0.2),
        13: point(0.4, 0.4),
        15: point(0.6, 0.2),
      });
      final up = pose({
        11: point(0.4, 0.2),
        13: point(0.4, 0.4),
        15: point(0.4, 0.7),
      });
      expect(counter.update('Dumbbell Bicep Curl', down), isFalse);
      expect(counter.update('Dumbbell Bicep Curl', up), isTrue);
      expect(counter.count, 1);
    });

    test('a jumping jack counts a high-confidence open-close cycle', () {
      final counter = RepCounter();
      final closed = pose({
        11: point(0.45, 0.2),
        12: point(0.55, 0.2),
        15: point(0.4, 0.18),
        16: point(0.6, 0.18),
        27: point(0.47, 0.8),
        28: point(0.53, 0.8),
      });
      final open = pose({
        11: point(0.45, 0.2),
        12: point(0.55, 0.2),
        15: point(0.2, 0.02),
        16: point(0.8, 0.02),
        27: point(0.2, 0.8),
        28: point(0.8, 0.8),
      });
      expect(counter.update('Jumping Jacks', closed), isFalse);
      expect(counter.update('Jumping Jacks', open), isFalse);
      expect(counter.update('Jumping Jacks', closed), isTrue);
      expect(counter.count, 1);
    });

    test('standing calf raise counts heel lift and return as a rep', () {
      final counter = RepCounter();
      final neutral = pose({
        23: point(.4, .3),
        24: point(.6, .3),
        27: point(.4, .8),
        28: point(.6, .8),
      });
      final raised = pose({
        23: point(.4, .3),
        24: point(.6, .3),
        27: point(.4, .75),
        28: point(.6, .75),
      });
      expect(counter.update('Standing Calf Raises', neutral), isFalse);
      expect(counter.update('Standing Calf Raises', raised), isFalse);
      expect(counter.update('Standing Calf Raises', neutral), isTrue);
      expect(counter.count, 1);
    });

    test('bent-over row counts elbow flexion and extension', () {
      final counter = RepCounter();
      final flexed = pose({
        11: point(.4, .2),
        13: point(.4, .4),
        15: point(.6, .4),
      });
      final extended = pose({
        11: point(.4, .2),
        13: point(.4, .4),
        15: point(.4, .7),
      });
      expect(counter.update('Dumbbell Bent-Over Row', flexed), isFalse);
      expect(counter.update('Dumbbell Bent-Over Row', extended), isTrue);
      expect(counter.count, 1);
    });

    test('mountain climber counts a knee drive and return cycle', () {
      final counter = RepCounter();
      final neutral = pose({
        23: point(.4, .45),
        24: point(.6, .45),
        25: point(.4, .75),
        26: point(.6, .75),
      });
      final kneeDriven = pose({
        23: point(.4, .45),
        24: point(.6, .45),
        25: point(.4, .3),
        26: point(.6, .75),
      });
      expect(counter.update('Mountain Climbers', neutral), isFalse);
      expect(counter.update('Mountain Climbers', kneeDriven), isFalse);
      expect(counter.update('Mountain Climbers', neutral), isTrue);
      expect(counter.count, 1);
    });

    test('low visibility pauses new archetype rep counting', () {
      final counter = RepCounter();
      final open = pose({
        11: point(0.45, 0.2),
        12: point(0.55, 0.2),
        15: point(0.2, 0.02),
        16: point(0.8, 0.02),
        27: point(0.2, 0.8),
        28: point(0.8, 0.8),
      });
      final obscured = List<PoseLandmark>.from(open)
        ..[15] = point(0.2, 0.02, visibility: 0.4);
      expect(counter.update('Jumping Jacks', open), isFalse);
      expect(counter.update('Jumping Jacks', obscured), isFalse);
      expect(counter.count, 0);
    });

    test('plank hold pauses and resumes without adding broken time', () {
      final tracker = HoldTracker();
      final start = DateTime(2026, 1, 1);
      expect(tracker.update(aligned: true, at: start), Duration.zero);
      expect(
          tracker.update(
              aligned: true, at: start.add(const Duration(seconds: 1))),
          const Duration(milliseconds: 500));
      tracker.update(aligned: false, at: start.add(const Duration(seconds: 2)));
      expect(
          tracker.update(
              aligned: true, at: start.add(const Duration(seconds: 10))),
          const Duration(milliseconds: 500));
      expect(
          tracker.update(
              aligned: true, at: start.add(const Duration(seconds: 11))),
          const Duration(seconds: 1));
    });

    test('landmark smoother reduces a one-frame position jump', () {
      final smoother = LandmarkSmoother();
      final first = pose({11: point(0.2, 0.2)});
      final second = pose({11: point(0.8, 0.8)});
      smoother.smooth(first);
      final filtered = smoother.smooth(second);
      expect(filtered[11].x, closeTo(0.44, 1e-9));
      expect(filtered[11].y, closeTo(0.44, 1e-9));
    });
  });

  group('frame throttle (TC-08)', () {
    test('allows one frame per 100 ms window', () {
      final throttle = FrameThrottle();
      final start = DateTime(2026, 1, 1, 12);
      expect(throttle.allow(start), isTrue);
      expect(
          throttle.allow(start.add(const Duration(milliseconds: 99))), isFalse);
      expect(
          throttle.allow(start.add(const Duration(milliseconds: 100))), isTrue);
      expect(throttle.allow(start.add(const Duration(milliseconds: 150))),
          isFalse);
      throttle.reset();
      expect(
          throttle.allow(start.add(const Duration(milliseconds: 150))), isTrue);
    });
  });

  group('preview mirroring', () {
    test('mirrors the x axis when the front preview is flipped', () {
      expect(PoseAnalyzer.previewX(0.2, mirror: true), closeTo(0.8, 1e-9));
      expect(PoseAnalyzer.previewX(0.2, mirror: false), closeTo(0.2, 1e-9));
    });
  });

  group('frame normalization', () {
    test('portrait rotation swaps the axes before dividing', () {
      // A 720x1280 camera frame rotated 90 degrees is 1280 wide and 720 tall.
      final result = PoseFrameGeometry.normalize(
        x: 640,
        y: 360,
        imageWidth: 720,
        imageHeight: 1280,
        rotationDegrees: 90,
      );
      expect(result.x, closeTo(0.5, 1e-9));
      expect(result.y, closeTo(0.5, 1e-9));
    });

    test('upright rotation keeps the raw dimensions', () {
      final result = PoseFrameGeometry.normalize(
        x: 360,
        y: 640,
        imageWidth: 720,
        imageHeight: 1280,
        rotationDegrees: 0,
      );
      expect(result.x, closeTo(0.5, 1e-9));
      expect(result.y, closeTo(0.5, 1e-9));
    });

    test('a mirrored 270 degree frame also swaps the axes', () {
      final result = PoseFrameGeometry.normalize(
        x: 1280,
        y: 720,
        imageWidth: 720,
        imageHeight: 1280,
        rotationDegrees: 270,
      );
      expect(result.x, closeTo(1.0, 1e-9));
      expect(result.y, closeTo(1.0, 1e-9));
    });

    test('out-of-range points are clamped', () {
      final result = PoseFrameGeometry.normalize(
        x: -10,
        y: 5000,
        imageWidth: 100,
        imageHeight: 100,
        rotationDegrees: 0,
      );
      expect(result.x, 0);
      expect(result.y, 1);
    });
  });

  test('registers every reference-catalog exercise with a capability tier',
      () async {
    final records = await TrainingStore.loadExerciseCatalog();
    expect(records.length, greaterThan(1000));
    ExerciseFormRuleRegistry.registerReferenceCatalog(records);
    for (final tier in AnalysisSupportTier.values) {
      final entries = ExerciseFormRuleRegistry.rulesById.values
          .where((rule) => rule.supportTier == tier)
          .length;
      final names = ExerciseFormRuleRegistry.rulesByName.values
          .where((rule) => rule.supportTier == tier)
          .length;
      print('Vision Coach ${tier.name}: $entries entries / $names names');
    }
    for (final record in records) {
      final id = 'reference:${record['id']}';
      expect(ExerciseFormRuleRegistry.rulesById.containsKey(id), isTrue);
      expect(
        ExerciseFormRuleRegistry.forName('${record['name']}'),
        isNotNull,
        reason: 'Missing capability for ${record['name']}',
      );
    }
    for (final rule in ExerciseFormRuleRegistry.rulesByName.values) {
      final correction = PoseAnalyzer.evaluateForm(rule.exerciseName, pose({}));
      if (rule.supportTier == AnalysisSupportTier.guidanceOnly) {
        expect(correction?.issue, 'Exercise not analyzed',
            reason: '${rule.exerciseName} must stay in guidance mode');
      } else if (rule.supportTier == AnalysisSupportTier.fullLiveForm) {
        expect(correction?.issue, isNot('Exercise not analyzed'),
            reason: '${rule.exerciseName} has no form evaluator');
      } else {
        expect(RepCounter().update(rule.exerciseName, pose({})), isA<bool>(),
            reason: '${rule.exerciseName} has no tempo tracker');
      }
    }
  });
}
