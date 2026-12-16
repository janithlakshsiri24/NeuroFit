import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/models/workout_plan.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/training/training_store.dart';

class _MemoryTrainingStore extends TrainingStore {
  bool _ready = false;
  String _uid = '';
  @override
  bool get ready => _ready;
  @override
  set ready(bool value) => _ready = value;
  @override
  String get uid => _uid;
  @override
  set uid(String value) => _uid = value;
  final Map<String, Map<String, dynamic>> records = {};
  var _nextId = 0;

  @override
  String newId() => 'session-${_nextId++}';

  @override
  Future<void> initialize(String userId) async {
    uid = userId;
    ready = true;
  }

  @override
  Future<void> edit(String kind, String id, Map<String, dynamic> fields) async {
    records[id] = {
      'id': id,
      'kind': kind,
      ...?records[id],
      ...fields,
    };
  }

  @override
  List<Map<String, dynamic>> rows(String kind) =>
      records.values.where((record) => record['kind'] == kind).toList();

  @override
  Future<void> autoSync() async {}
}

class _FailingTrainingStore extends _MemoryTrainingStore {
  @override
  Future<void> initialize(String userId) async {
    throw StateError('disk unavailable');
  }
}

void main() {
  testWidgets('adaptive catalog workout uses operation store offline',
      (tester) async {
    final store = _MemoryTrainingStore();
    final provider = WorkoutProvider(trainingStore: store);
    await provider.fetchDailyWorkout(ReadinessScore(
      date: DateTime(2026, 12, 12),
      score: 85,
      hrv: 55,
      restingHr: 58,
      sleepHours: 8,
      stressLevel: null,
      recoveryQuality: 85,
      recommendation: 'Ready for strength training.',
    ));

    await provider.startWorkout(userId: 'offline-user');
    final active = store.rows('session').single;
    expect(active['source'], 'adaptive_catalog');
    expect(active['finished'], isFalse);
    expect(active['snapshot'], isNotEmpty);

    expect(provider.todaysWorkout!.exercises, isNotEmpty);
    final exercise = provider.todaysWorkout!.exercises.first;
    provider.recordCompletedSet(exercise.id, 8);
    await provider.endWorkout();
    final completed = store.rows('session').single;
    expect(completed['finished'], isTrue);
    expect(DateTime.tryParse('${completed['finishedAt']}'), isNotNull);
    expect(completed['completedExercises'], hasLength(1));
    expect(
        (completed['completedExercises'] as List).single['completedReps'], 8);
    expect(completed['caloriesBurned'], isNull);
    expect(completed['averageHeartRate'], isNull);
    expect(provider.history.single.status, 'completed');

    provider.dispose();
    store.dispose();
  });

  test('does not start an unpersisted workout when canonical storage fails',
      () async {
    final store = _FailingTrainingStore();
    final provider = WorkoutProvider(trainingStore: store);
    final plan = WorkoutPlan(
      id: 'plan-1',
      name: 'Test',
      description: '',
      intensity: 'Low',
      durationMinutes: 10,
      exercises: const [],
      readinessThresholdMin: 0,
      readinessThresholdMax: 100,
      tags: const [],
    );

    await expectLater(
      provider.startWorkout(userId: 'user-1', plan: plan),
      throwsA(isA<StateError>()),
    );
    expect(provider.isWorkoutActive, isFalse);
    expect(provider.currentSession, isNull);
    expect(provider.history, isEmpty);
    expect(store.records, isEmpty);
    provider.dispose();
    store.dispose();
  });
}
