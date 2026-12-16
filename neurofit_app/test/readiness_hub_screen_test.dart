import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/models/user_profile.dart';
import 'package:neurofit_app/models/workout_plan.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/health_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/screens/readiness_hub_screen.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Home shows loading skeleton while canonical store initializes',
      (tester) async {
    final store = _FakeTrainingStore(delayInitialization: true);
    await tester.pumpWidget(_homeApp(
      auth: _FakeAuthProvider(_profile()),
      health: _FakeHealthProvider(),
      store: store,
      workout: _FakeWorkoutProvider(store),
    ));

    expect(find.byType(UiSkeletonBlock), findsWidgets);
    store.finishInitialization();
    await tester.pumpAndSettle();
    expect(find.text('Today\'s suggestion'), findsOneWidget);
  });

  testWidgets('Home uses measured readiness and canonical local stats',
      (tester) async {
    final score = _readiness(78);
    final store = _FakeTrainingStore(
      sessions: [
        {'finished': true, 'abandoned': false},
        {'finished': true, 'abandoned': true},
        {'finished': false},
      ],
      readiness: [score],
    );
    await tester.pumpWidget(_homeApp(
      auth: _FakeAuthProvider(_profile()),
      health: _FakeHealthProvider(score: score),
      store: store,
      workout: _FakeWorkoutProvider(store, plan: _plan()),
    ));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is UiText &&
            RegExp(r'Good (morning|afternoon|evening)').hasMatch(widget.text),
      ),
      findsOneWidget,
    );
    expect(find.text('Riley'), findsOneWidget);
    expect(find.text('Local Mode'), findsOneWidget);
    expect(find.text('Health Connect Disconnected'), findsOneWidget);
    expect(find.text('78'), findsOneWidget);
    expect(find.text('Balanced circuit'), findsWidgets);
    expect(find.text('Completed sessions'), findsOneWidget);
    expect(find.text('Readiness days'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('Start today\'s session'), findsOneWidget);
  });

  testWidgets('Home keeps unavailable readiness as an em dash with empty state',
      (tester) async {
    final store = _FakeTrainingStore();
    await tester.pumpWidget(_homeApp(
      auth: _FakeAuthProvider(_profile()),
      health: _FakeHealthProvider(),
      store: store,
      workout: _FakeWorkoutProvider(store),
    ));
    await tester.pumpAndSettle();

    expect(find.text('—'), findsWidgets);
    expect(find.text('Readiness unavailable'), findsOneWidget);
    expect(find.text('No training history yet'), findsOneWidget);
    expect(find.text('Open Vision Coach'), findsOneWidget);
  });

  testWidgets('Home error state retries loading local data', (tester) async {
    final store = _FakeTrainingStore(failFirstInitialization: true);
    await tester.pumpWidget(_homeApp(
      auth: _FakeAuthProvider(_profile()),
      health: _FakeHealthProvider(),
      store: store,
      workout: _FakeWorkoutProvider(store),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Today is unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Today\'s suggestion'), findsOneWidget);
  });
}

Widget _homeApp({
  required AuthProvider auth,
  required HealthProvider health,
  required _FakeTrainingStore store,
  required WorkoutProvider workout,
}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<HealthProvider>.value(value: health),
        ChangeNotifierProvider<TrainingStore>.value(value: store),
        ChangeNotifierProvider<WorkoutProvider>.value(value: workout),
      ],
      child: const MaterialApp(home: ReadinessHubScreen()),
    );

UserProfile _profile() => UserProfile(
      id: 'offline_demo_home',
      email: 'riley@example.test',
      displayName: 'Riley Active',
      age: 29,
      gender: 'unspecified',
      heightCm: 170,
      weightKg: 65,
      fitnessGoal: 'general_fitness',
      workoutDaysPerWeek: 3,
      activityLevel: 'moderate',
      experienceLevel: 'beginner',
      isOnboardingComplete: true,
      createdAt: DateTime.utc(2026),
    );

ReadinessScore _readiness(int value) => ReadinessScore(
      date: DateTime.now().toUtc(),
      score: value,
      hrv: 55,
      restingHr: 60,
      sleepHours: 7,
      stressLevel: null,
      recoveryQuality: null,
      recommendation: 'Moderate training is suitable today.',
    );

WorkoutPlan _plan() => WorkoutPlan(
      id: 'local-test-plan',
      name: 'Balanced circuit',
      description: 'A test recommendation based on measured readiness.',
      intensity: 'Moderate',
      durationMinutes: 30,
      exercises: const [],
      readinessThresholdMin: 60,
      readinessThresholdMax: 79,
      tags: const ['Adaptive', 'Offline'],
    );

class _FakeAuthProvider extends AuthProvider {
  _FakeAuthProvider(this.profile) : super(firebaseAvailable: false);
  final UserProfile? profile;

  @override
  UserProfile? get user => profile;

  @override
  bool get restoring => false;

  @override
  bool get isLoading => false;

  @override
  bool get isDemoMode => true;
}

class _FakeHealthProvider extends HealthProvider {
  _FakeHealthProvider({this.score});
  final ReadinessScore? score;

  @override
  ReadinessScore? get readinessScore => score;

  @override
  bool get isConnected => false;

  @override
  bool get hasHealthDataConsent => false;

  @override
  bool get isLoading => false;

  @override
  String get connectionStatus => 'Health permissions are not granted.';

  @override
  Future<void> initialize({String? userId}) async {}

  @override
  Future<void> fetchBiometricHistory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {}
}

class _FakeWorkoutProvider extends WorkoutProvider {
  _FakeWorkoutProvider(TrainingStore store, {this.plan})
      : super(trainingStore: store);
  final WorkoutPlan? plan;

  @override
  WorkoutPlan? get todaysWorkout => plan;

  @override
  bool get isLoading => false;

  @override
  Future<void> fetchDailyWorkout(ReadinessScore readiness) async {}
}

class _FakeTrainingStore extends TrainingStore {
  _FakeTrainingStore({
    this.sessions = const [],
    this.readiness = const [],
    this.delayInitialization = false,
    this.failFirstInitialization = false,
  });

  final List<Record> sessions;
  final List<ReadinessScore> readiness;
  final bool delayInitialization;
  final bool failFirstInitialization;
  bool _failed = false;
  Completer<void>? _initialization;

  void finishInitialization() => _initialization?.complete();

  @override
  Future<void> initialize(String userId) async {
    if (failFirstInitialization && !_failed) {
      _failed = true;
      throw StateError('Local storage unavailable');
    }
    if (delayInitialization) {
      _initialization = Completer<void>();
      await _initialization!.future;
    }
    uid = userId;
    ready = true;
    notifyListeners();
  }

  @override
  List<Record> rows(String kind) =>
      kind == 'session' ? sessions : const <Record>[];

  @override
  List<ReadinessScore> readinessHistory({int? limit}) => readiness;
}
