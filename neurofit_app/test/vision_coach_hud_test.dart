import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/vision_coach_provider.dart';
import 'package:neurofit_app/screens/vision_coach_hud.dart';
import 'package:neurofit_app/services/mediapipe_service.dart';
import 'package:neurofit_app/theme/neurofit_theme.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('camera initialization and permission error provide retry',
      (tester) async {
    final coach = _HudVisionCoachProvider(
      waitForFirstInitialization: true,
      failFirstInitialization: true,
    );
    await tester.pumpWidget(_hudApp(coach, const VisionCoachHud()));
    await tester.pump();

    expect(find.text('Preparing camera…'), findsOneWidget);
    expect(find.byTooltip('Back from Vision Coach'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, NeuroFitVisionHudTokens.canvas);
    expect(find.byType(CameraPreview), findsNothing);

    coach.finishFirstInitialization();
    await tester.pumpAndSettle();
    expect(find.text('Camera permission denied.'), findsOneWidget);
    expect(find.text('Retry camera'), findsOneWidget);

    await tester.tap(find.text('Retry camera'));
    await tester.pumpAndSettle();
    expect(coach.initializationAttempts, 2);
    expect(find.text('Camera ready when you are'), findsOneWidget);
    expect(find.text('Retry camera'), findsNothing);
  });

  testWidgets('guidance-only exercise keeps honest guidance and image guide',
      (tester) async {
    final coach = _HudVisionCoachProvider(cameraReady: true);
    await tester.pumpWidget(_hudApp(
      coach,
      const VisionCoachHud(exerciseName: 'Dumbbell Bench Press'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Guidance Mode'), findsOneWidget);
    expect(
        find.text(
            'Use the exercise guide; this movement is not graded by the camera.'),
        findsOneWidget);
    expect(find.text('Exercise images & steps'), findsOneWidget);
    expect(find.text('Camera guidance unavailable'), findsOneWidget);
    expect(find.byType(CameraPreview), findsNothing);
    expect(tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        NeuroFitVisionHudTokens.canvas);

    await tester.tap(find.descendant(
      of: find.byType(OutlinedButton),
      matching: find.text('Dumbbell Bench Press'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Choose an exercise'), findsOneWidget);
    expect(find.text('Search all workout exercises'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Dumbbell Bench Press');
    await tester.pumpAndSettle();
    expect(find.text('Guidance Mode'), findsWidgets);
    expect(find.text('Any View'), findsOneWidget);
  });

  testWidgets('active live tracking shows rep counter and stop control',
      (tester) async {
    final coach = _HudVisionCoachProvider(
      cameraReady: true,
      analyzing: true,
      reps: 8,
    );
    await tester.pumpWidget(_hudApp(coach, const VisionCoachHud()));
    await tester.pumpAndSettle();

    expect(find.text('AI Live Form'), findsOneWidget);
    expect(find.text('08 / 12'), findsOneWidget);
    expect(find.text('Stop form check'), findsOneWidget);
    expect(find.byTooltip('Back from Vision Coach'), findsOneWidget);
    expect(find.text('Camera preview unavailable'), findsOneWidget);
    expect(find.byType(CameraPreview), findsNothing);
  });
}

Widget _hudApp(_HudVisionCoachProvider coach, VisionCoachHud hud) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _HudAuthProvider()),
        ChangeNotifierProvider<TrainingStore>.value(value: TrainingStore()),
        ChangeNotifierProvider<VisionCoachProvider>.value(value: coach),
      ],
      child: MaterialApp(home: hud),
    );

class _HudAuthProvider extends AuthProvider {
  _HudAuthProvider() : super(firebaseAvailable: false);

  @override
  bool get restoring => false;

  @override
  bool get isLoading => false;

  @override
  bool get isDemoMode => true;
}

class _HudVisionCoachProvider extends VisionCoachProvider {
  _HudVisionCoachProvider({
    bool cameraReady = false,
    bool analyzing = false,
    this.waitForFirstInitialization = false,
    this.failFirstInitialization = false,
    this.reps = 0,
  })  : _cameraReady = cameraReady,
        _analyzing = analyzing,
        super(trainingStore: TrainingStore());

  bool _cameraReady;
  bool _analyzing;
  final bool waitForFirstInitialization;
  final bool failFirstInitialization;
  final int reps;
  final Completer<void> _firstInitialization = Completer<void>();
  int initializationAttempts = 0;
  String? _cameraError;

  @override
  bool get isCameraReady => _cameraReady;

  @override
  bool get isAnalyzing => _analyzing;

  @override
  int get repetitionCount => reps;

  @override
  Duration get holdDuration => Duration.zero;

  @override
  String? get cameraError => _cameraError;

  @override
  CameraController? get cameraController => null;

  @override
  bool get mirrorPreview => false;

  @override
  List<PoseLandmark> get poseLandmarks => const [];

  void finishFirstInitialization() => _firstInitialization.complete();

  @override
  Future<void> initializeCamera() async {
    initializationAttempts++;
    if (initializationAttempts == 1 && waitForFirstInitialization) {
      await _firstInitialization.future;
    }
    if (initializationAttempts == 1 && failFirstInitialization) {
      _cameraError = 'Camera permission denied.';
      _cameraReady = false;
    } else {
      _cameraError = null;
      _cameraReady = true;
    }
    notifyListeners();
  }

  @override
  void stopAnalysis() {
    _analyzing = false;
    notifyListeners();
  }
}
