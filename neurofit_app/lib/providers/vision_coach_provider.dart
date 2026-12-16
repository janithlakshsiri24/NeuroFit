import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import '../services/mediapipe_service.dart';
import '../services/youtube_service.dart';
import '../training/training_store.dart';

class VisionCoachProvider extends ChangeNotifier {
  VisionCoachProvider({TrainingStore? trainingStore})
      : _trainingStore = trainingStore ?? TrainingStore(),
        _ownsTrainingStore = trainingStore == null;

  final MediaPipeService _mediaPipeService = MediaPipeService();
  final YouTubeService _youTubeService = YouTubeService();
  final TrainingStore _trainingStore;
  final bool _ownsTrainingStore;
  final RepCounter _repCounter = RepCounter();
  final FrameThrottle _frameThrottle = FrameThrottle();
  final LandmarkSmoother _landmarkSmoother = LandmarkSmoother();
  final HoldTracker _holdTracker = HoldTracker();

  bool _isCameraReady = false;
  bool _isAnalyzing = false;
  FormCorrection? _lastCorrection;
  List<FormCorrection> _corrections = [];
  Map<String, String>? _currentTutorial;
  bool _isProcessing = false;
  bool _isTutorialLoading = false;
  String? _currentExercise;
  String? _tutorialForIssue;
  String? _tutorialExerciseName;
  int _tutorialRequestId = 0;
  String? _historyUserId;
  String? _historySessionId;
  CameraController? _cameraController;
  String? _cameraError;
  bool _disposed = false;
  int get repetitionCount => _repCounter.count;
  Duration get holdDuration => _holdTracker.elapsed;

  bool get isCameraReady => _isCameraReady;
  bool get isAnalyzing => _isAnalyzing;
  FormCorrection? get lastCorrection => _lastCorrection;
  List<FormCorrection> get corrections => _corrections;
  Map<String, String>? get currentTutorial => _currentTutorial;
  bool get isProcessing => _isProcessing;
  bool get isTutorialLoading => _isTutorialLoading;
  String? get tutorialExerciseName => _tutorialExerciseName;
  String? get currentExercise => _currentExercise;
  List<PoseLandmark> get poseLandmarks =>
      _mediaPipeService.currentLandmarks ?? const [];
  CameraController? get cameraController => _cameraController;
  String? get cameraError => _cameraError;
  bool get mirrorPreview =>
      _cameraController?.description.lensDirection == CameraLensDirection.front;
  DateTime? _lastCorrectionAt;

  void setHistoryContext({required String userId, String? sessionId}) {
    _historyUserId = userId.trim().isEmpty ? null : userId;
    _historySessionId = sessionId;
  }

  Future<void> recordFormCorrection(FormCorrection correction,
      {DateTime? at}) async {
    final userId = _historyUserId;
    if (userId == null) return;
    try {
      if (!_trainingStore.ready || _trainingStore.uid != userId) {
        await _trainingStore.initialize(userId);
      }
      if (_disposed || _historyUserId != userId) return;
      await _trainingStore.recordFormEvent(
        exerciseName: correction.exerciseName,
        issue: correction.issue,
        correction: correction.correction,
        severity: correction.severity,
        sessionId: _historySessionId,
        at: at,
      );
      _trainingStore.autoSync();
    } catch (error) {
      debugPrint('Form correction is visible but could not be saved: $error');
    }
  }

  /// The frame loop and the YouTube lookup both notify asynchronously, so a
  /// late result can arrive after the HUD has been disposed.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initializeCamera() async {
    if (_isCameraReady || _cameraController?.value.isInitialized == true) {
      return;
    }
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('No camera was found on this device.');
      }
      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      await _mediaPipeService.initialize();
      _cameraController = controller;
      _cameraError = null;
      _isCameraReady = true;
      _notify();
    } catch (error) {
      await controller?.dispose();
      _cameraController = null;
      _cameraError = 'Camera could not start: $error';
      _isCameraReady = false;
      _notify();
    }
  }

  Future<void> startAnalysis({String exerciseName = 'current_exercise'}) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    _currentExercise = exerciseName;
    _lastCorrection = null;
    _currentTutorial = null;
    _tutorialForIssue = null;
    _corrections = [];
    _repCounter.reset();
    _landmarkSmoother.reset();
    _holdTracker.reset();
    _frameThrottle.reset();
    _lastCorrectionAt = null;
    _isAnalyzing = true;
    await _cameraController!.startImageStream(processFrame);
    _notify();
  }

  void stopAnalysis() {
    _isAnalyzing = false;
    _holdTracker.update(aligned: false, at: DateTime.now());
    _currentExercise = null;
    _lastCorrection = null;
    _tutorialRequestId++;
    _isTutorialLoading = false;
    if (_cameraController?.value.isStreamingImages == true) {
      _cameraController!.stopImageStream();
    }
    _notify();
  }

  Future<void> processFrame(CameraImage cameraImage) async {
    if (!_isAnalyzing || _isProcessing) return;
    if (!_frameThrottle.allow(DateTime.now())) return;
    _isProcessing = true;

    try {
      final camera = _cameraController!.description;
      final landmarks = await _mediaPipeService.processFrame(
        cameraImage,
        camera: camera,
        sensorOrientation: camera.sensorOrientation,
        deviceOrientation: _cameraController!.value.deviceOrientation,
      );
      // The athlete may have stopped the check while the frame was in flight.
      if (!_isAnalyzing) return;
      if (landmarks.isEmpty) {
        _lastCorrection = null;
        _holdTracker.update(aligned: false, at: DateTime.now());
        _notify();
        return;
      }
      final stableLandmarks = _landmarkSmoother.smooth(landmarks);
      final exercise = _currentExercise ?? 'current_exercise';
      _repCounter.update(exercise, stableLandmarks);

      final correction = _mediaPipeService.checkForm(exercise, stableLandmarks);
      if (correction == null) {
        _notify();
        return;
      }
      _lastCorrection = correction;
      if (ExerciseFormRuleRegistry.forName(exercise)?.archetype ==
          MovementArchetype.isometricHold) {
        _holdTracker.update(
          aligned: correction.issue == 'Form looks good',
          at: DateTime.now(),
        );
      }
      final now = DateTime.now();
      if (correction.severity != 'info' &&
          (_corrections.isEmpty ||
              _corrections.last.issue != correction.issue ||
              _lastCorrectionAt == null ||
              now.difference(_lastCorrectionAt!).inSeconds >= 5)) {
        _lastCorrectionAt = now;
        _corrections.add(correction);
        unawaited(recordFormCorrection(correction, at: now));
        if (_tutorialForIssue != correction.issue) {
          _tutorialForIssue = correction.issue;
          _fetchTutorialForCorrection(correction);
        }
      }
      _notify();
    } catch (error) {
      _cameraError = 'Pose analysis stopped: $error';
      stopAnalysis();
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _fetchTutorialForCorrection(FormCorrection correction) async {
    final requestId = ++_tutorialRequestId;
    _tutorialExerciseName = correction.exerciseName;
    _currentTutorial = null;
    _isTutorialLoading = true;
    _notify();
    final tutorial = await _youTubeService.searchExerciseTutorial(
      correction.exerciseName,
      issue: correction.issue,
    );
    if (_disposed || requestId != _tutorialRequestId) return;
    _currentTutorial = tutorial;
    _isTutorialLoading = false;
    _notify();
  }

  Future<void> loadExerciseTutorial(String exerciseName) async {
    final requestId = ++_tutorialRequestId;
    _tutorialExerciseName = exerciseName;
    _currentTutorial = null;
    _isTutorialLoading = true;
    _notify();
    final tutorial = await _youTubeService.searchExerciseTutorial(exerciseName);
    if (_disposed || requestId != _tutorialRequestId) return;
    _currentTutorial = tutorial;
    _isTutorialLoading = false;
    _notify();
  }

  Future<void> sendHeartRate(int bpm) async {
    // No placeholder identity is sent to the telemetry server.
  }

  Future<void> sendWorkoutStatus(String status, double progress) async {
    // Reserved for authenticated workout-session synchronization.
  }

  @override
  void dispose() {
    _disposed = true;
    _isAnalyzing = false;
    _mediaPipeService.dispose();
    _cameraController?.dispose();
    if (_ownsTrainingStore) _trainingStore.dispose();
    super.dispose();
  }
}
