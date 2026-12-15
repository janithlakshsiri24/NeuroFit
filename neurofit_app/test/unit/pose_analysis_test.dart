import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/services/pose_analysis.dart';

/// Builds a full 33-point pose with every landmark visible, then lets a test
/// place only the joints it cares about.
List<PoseLandmark> pose(Map<int, PoseLandmark> overrides) => List.generate(
      33,
      (index) =>
          overrides[index] ??
          const PoseLandmark(x: 0.5, y: 0.5, z: 0, visibility: 1),
    );

PoseLandmark point(double x, double y, {double visibility = 1}) =>
    PoseLandmark(x: x, y: y, z: 0, visibility: visibility);

void main() {
  group('joint angle', () {
    test('straight limb is 180 degrees', () {
      final angle = PoseAnalyzer.jointAngle(
          point(0, 0), point(0.5, 0), point(1, 0));
      expect(angle, closeTo(180, 0.001));
    });

    test('right angle is 90 degrees', () {
      final angle = PoseAnalyzer.jointAngle(
          point(0, 0), point(0.5, 0), point(0.5, 0.5));
      expect(angle, closeTo(90, 0.001));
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

    test('a shallow squat warns about depth when the hip angle stays open',
        () {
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
      expect(
          throttle.allow(start.add(const Duration(milliseconds: 150))), isFalse);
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
}
