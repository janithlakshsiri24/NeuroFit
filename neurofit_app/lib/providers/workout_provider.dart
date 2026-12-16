import 'package:flutter/foundation.dart';
import '../models/exercise.dart';
import '../models/workout_plan.dart';
import '../models/workout_session.dart';
import '../models/readiness_score.dart';
import '../services/api_service.dart';
import '../training/training_store.dart';

class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider({TrainingStore? trainingStore})
      : _trainingStore = trainingStore ?? TrainingStore(),
        _ownsTrainingStore = trainingStore == null;

  final ApiService _apiService = ApiService();
  final TrainingStore _trainingStore;
  final bool _ownsTrainingStore;
  WorkoutPlan? _todaysWorkout;
  WorkoutSession? _currentSession;
  List<WorkoutSession> _history = [];
  bool _isLoading = false;
  bool _isWorkoutActive = false;
  String? _trainingSessionId;

  WorkoutPlan? get todaysWorkout => _todaysWorkout;
  WorkoutSession? get currentSession => _currentSession;
  List<WorkoutSession> get history => _history;
  bool get isLoading => _isLoading;
  bool get isWorkoutActive => _isWorkoutActive;

  @override
  void dispose() {
    if (_ownsTrainingStore) _trainingStore.dispose();
    super.dispose();
  }

  Future<void> fetchDailyWorkout(ReadinessScore readiness) async {
    _isLoading = true;
    notifyListeners();

    try {
      final score = readiness.score;
      if (score == null) {
        _todaysWorkout = null;
      } else {
        _todaysWorkout = await _apiService.fetchDailyWorkout(score);
      }
    } catch (_) {
      _todaysWorkout = _buildFallbackWorkout(readiness);
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Proposal Appendix E: below this readiness the athlete is in critical
  /// recovery and must never be offered loaded or high-intensity training,
  /// whatever the bands below produce. Kept as an explicit, separately tested
  /// rule so retuning the bands cannot silently remove the safety floor.
  static const int criticalReadinessThreshold = 25;

  WorkoutPlan _buildFallbackWorkout(ReadinessScore readiness) {
    final score = readiness.score ?? 0;
    // Deliberately redundant with the bands: it is the auditable expression of
    // the safety requirement, mirroring WorkoutEngine._apply_safety_floor.
    final isCritical = score < criticalReadinessThreshold;
    final isHigh = !isCritical && score >= 80;
    final isModerate = !isCritical && score >= 60;
    final isLow = !isCritical && score >= 40;

    return WorkoutPlan(
      id: 'fallback',
      name: isHigh
          ? 'Full Body Strength'
          : isModerate
              ? 'Moderate Circuit'
              : isLow
                  ? 'Light Mobility'
                  : 'Active Recovery',
      description: readiness.recommendation,
      intensity: isHigh
          ? 'High'
          : isModerate
              ? 'Moderate'
              : 'Low',
      durationMinutes: isHigh
          ? 45
          : isModerate
              ? 35
              : isLow
                  ? 25
                  : 20,
      exercises: _getFallbackExercises(isHigh, isModerate, isLow),
      readinessThresholdMin: isHigh
          ? 80
          : isModerate
              ? 60
              : isLow
                  ? 40
                  : 0,
      readinessThresholdMax: isHigh
          ? 100
          : isModerate
              ? 79
              : isLow
                  ? 59
                  : 39,
      tags: ['Adaptive', 'Offline'],
    );
  }

  List<Exercise> _getFallbackExercises(
      bool isHigh, bool isModerate, bool isLow) {
    if (!isModerate) {
      return [
        if (isLow)
          Exercise(
            id: 'ex6',
            name: 'Glute Bridges',
            description: 'Hip activation',
            muscleGroup: 'Glutes',
            difficulty: 'Beginner',
            sets: 3,
            reps: 12,
            durationSeconds: 45,
            videoTutorialId: '',
            formTips: ['Squeeze glutes', 'Neutral spine'],
            category: 'strength',
          ),
        if (isLow)
          Exercise(
            id: 'ex7',
            name: 'Bird Dogs',
            description: 'Core stability',
            muscleGroup: 'Core',
            difficulty: 'Intermediate',
            sets: 3,
            reps: 8,
            durationSeconds: 45,
            videoTutorialId: '',
            formTips: ['Slow & controlled', "Don't arch"],
            category: 'core',
          ),
        Exercise(
          id: 'ex8',
          name: "Child's Pose",
          description: 'Restorative stretch',
          muscleGroup: 'Full Body',
          difficulty: 'Beginner',
          sets: 1,
          reps: 1,
          durationSeconds: 60,
          videoTutorialId: '',
          formTips: ['Breathe deep', 'Relax shoulders'],
          category: 'flexibility',
        ),
      ];
    }
    return [
      {
        'id': '1',
        'name': 'Push Ups',
        'description': 'Classic chest exercise',
        'muscleGroup': 'Chest',
        'difficulty': 'Beginner',
        'sets': isHigh ? 4 : 3,
        'reps': isHigh ? 12 : 10,
        'durationSeconds': 60,
        'videoTutorialId': '',
        'formTips': [
          'Keep body in a straight line',
          'Elbows at 45 degrees',
          'Full range of motion',
        ],
        'category': 'strength',
      },
      {
        'id': '2',
        'name': 'Bodyweight Squats',
        'description': 'Fundamental lower body movement',
        'muscleGroup': 'Legs',
        'difficulty': 'Beginner',
        'sets': isHigh ? 4 : 3,
        'reps': isHigh ? 15 : 12,
        'durationSeconds': 60,
        'videoTutorialId': '',
        'formTips': [
          'Keep weight in heels',
          'Knees track over toes',
          'Chest up',
        ],
        'category': 'strength',
      },
      {
        'id': '3',
        'name': 'Plank',
        'description': 'Core stability exercise',
        'muscleGroup': 'Core',
        'difficulty': 'Beginner',
        'sets': 3,
        'reps': 1,
        'durationSeconds': isHigh ? 45 : 30,
        'videoTutorialId': '',
        'formTips': [
          'Straight line from head to heels',
          'Engage core and glutes',
          'Breathe steadily',
        ],
        'category': 'core',
      },
      if (isHigh || isModerate)
        {
          'id': '4',
          'name': 'Lunges',
          'description': 'Unilateral leg exercise',
          'muscleGroup': 'Legs',
          'difficulty': 'Intermediate',
          'sets': 3,
          'reps': isHigh ? 12 : 10,
          'durationSeconds': 60,
          'videoTutorialId': '',
          'formTips': [
            'Front knee aligned with ankle',
            'Torso upright',
            'Step far enough for 90-degree angles',
          ],
          'category': 'strength',
        },
    ].map((e) => _exerciseFromMap(e as Map<String, dynamic>)).toList();
  }

  Exercise _exerciseFromMap(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      muscleGroup: json['muscleGroup'],
      difficulty: json['difficulty'],
      sets: json['sets'],
      reps: json['reps'],
      durationSeconds: json['durationSeconds'],
      videoTutorialId: json['videoTutorialId'],
      formTips: List<String>.from(json['formTips']),
      category: json['category'],
    );
  }

  Future<void> startWorkout(
      {String userId = TrainingStore.offlineAccountId,
      WorkoutPlan? plan}) async {
    if (plan != null && !_isWorkoutActive) _todaysWorkout = plan;
    if (_isWorkoutActive || _todaysWorkout == null) return;
    final startedAt = DateTime.now();
    late final String sessionId;
    try {
      if (!_trainingStore.ready || _trainingStore.uid != userId) {
        await _trainingStore.initialize(userId);
      }
      sessionId = _trainingStore.newId();
      final workout = _todaysWorkout!;
      await _trainingStore.edit('session', sessionId, {
        'source': 'adaptive_catalog',
        'workoutPlanId': workout.id,
        'name': workout.name,
        'date': startedAt.toIso8601String(),
        'finished': false,
        'snapshot': workout.exercises
            .map((exercise) => {
                  'exerciseId': exercise.id,
                  'name': exercise.name,
                  'sets': exercise.sets,
                  'reps': exercise.reps,
                  'durationSeconds': exercise.durationSeconds,
                })
            .toList(),
      });
    } catch (error) {
      _trainingSessionId = null;
      debugPrint(
          'Workout was not started because local storage failed: $error');
      rethrow;
    }
    _trainingSessionId = sessionId;
    _currentSession = WorkoutSession(
      id: sessionId,
      workoutPlanId: _todaysWorkout!.id,
      userId: userId,
      startTime: startedAt,
      status: 'active',
      caloriesBurned: null,
      averageHeartRate: null,
      formCorrections: 0,
      completedExercises: [],
    );
    _isWorkoutActive = true;
    notifyListeners();
  }

  Future<void> endWorkout() async {
    if (!_isWorkoutActive ||
        _currentSession == null ||
        _currentSession!.status != 'active') {
      return;
    }
    if (_currentSession != null) {
      final completedExercises = _currentSession!.completedExercises;
      final completedSession = WorkoutSession(
        id: _currentSession!.id,
        workoutPlanId: _currentSession!.workoutPlanId,
        userId: _currentSession!.userId,
        startTime: _currentSession!.startTime,
        endTime: DateTime.now(),
        status: 'completed',
        caloriesBurned: _currentSession!.caloriesBurned,
        averageHeartRate: _currentSession!.averageHeartRate,
        formCorrections: _currentSession!.formCorrections,
        completedExercises: completedExercises,
      );
      try {
        if (_trainingSessionId != null &&
            _trainingStore.ready &&
            _trainingStore.uid == completedSession.userId) {
          await _trainingStore.edit('session', _trainingSessionId!, {
            'finished': true,
            'finishedAt': completedSession.endTime!.toIso8601String(),
            'caloriesBurned': completedSession.caloriesBurned,
            'averageHeartRate': completedSession.averageHeartRate,
            'formCorrections': completedSession.formCorrections,
            'completedExercises': completedSession.completedExercises
                .map((exercise) => exercise.toJson())
                .toList(),
          });
          _trainingStore.autoSync();
        } else {
          throw StateError('Workout storage is unavailable for this account');
        }
      } catch (error) {
        debugPrint(
            'Workout completion was not saved; retry is possible: $error');
        rethrow;
      }
      _currentSession = completedSession;
      _history.insert(0, completedSession);
      _trainingSessionId = null;
    }
    _isWorkoutActive = false;
    notifyListeners();
  }

  Future<void> abandonWorkout() async {
    if (!_isWorkoutActive || _currentSession == null) return;
    if (_trainingSessionId != null &&
        _trainingStore.ready &&
        _trainingStore.uid == _currentSession!.userId) {
      await _trainingStore.edit('session', _trainingSessionId!, {
        'finished': false,
        'abandoned': true,
        'finishedAt': DateTime.now().toIso8601String(),
      });
      _trainingStore.autoSync();
    }
    _currentSession = null;
    _trainingSessionId = null;
    _isWorkoutActive = false;
    notifyListeners();
  }

  void recordCompletedSet(String exerciseId, int reps) {
    final session = _currentSession;
    if (!_isWorkoutActive || session == null || reps < 0) return;
    final exercises = List<CompletedExercise>.from(session.completedExercises);
    final index = exercises.indexWhere((e) => e.exerciseId == exerciseId);
    final previous = index < 0 ? null : exercises[index];
    final updated = CompletedExercise(
      exerciseId: exerciseId,
      completedSets: (previous?.completedSets ?? 0) + 1,
      completedReps: (previous?.completedReps ?? 0) + reps,
      formCorrect: null,
      corrections: previous?.corrections ?? const [],
    );
    if (index < 0) {
      exercises.add(updated);
    } else {
      exercises[index] = updated;
    }
    _currentSession = WorkoutSession(
      id: session.id,
      workoutPlanId: session.workoutPlanId,
      userId: session.userId,
      startTime: session.startTime,
      status: session.status,
      caloriesBurned: session.caloriesBurned,
      averageHeartRate: session.averageHeartRate,
      formCorrections: session.formCorrections,
      completedExercises: exercises,
    );
    notifyListeners();
  }

  void updateCaloriesBurned(int calories) {
    if (!_isWorkoutActive || _currentSession == null || calories < 0) return;
    _currentSession = WorkoutSession(
      id: _currentSession!.id,
      workoutPlanId: _currentSession!.workoutPlanId,
      userId: _currentSession!.userId,
      startTime: _currentSession!.startTime,
      endTime: _currentSession!.endTime,
      status: _currentSession!.status,
      caloriesBurned: (_currentSession!.caloriesBurned ?? 0) + calories,
      averageHeartRate: _currentSession!.averageHeartRate,
      formCorrections: _currentSession!.formCorrections,
      completedExercises: _currentSession!.completedExercises,
    );
    notifyListeners();
  }

  void incrementFormCorrections() {
    if (_currentSession == null) return;
    _currentSession = WorkoutSession(
      id: _currentSession!.id,
      workoutPlanId: _currentSession!.workoutPlanId,
      userId: _currentSession!.userId,
      startTime: _currentSession!.startTime,
      endTime: _currentSession!.endTime,
      status: _currentSession!.status,
      caloriesBurned: _currentSession!.caloriesBurned,
      averageHeartRate: _currentSession!.averageHeartRate,
      formCorrections: _currentSession!.formCorrections + 1,
      completedExercises: _currentSession!.completedExercises,
    );
    notifyListeners();
  }
}
