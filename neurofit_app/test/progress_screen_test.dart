import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/models/user_profile.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/health_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/screens/progress_screen.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Activity shows loading skeleton during TrainingStore setup',
      (tester) async {
    final store = _FakeTrainingStore(delayInitialization: true);
    await tester.pumpWidget(_activityApp(store));
    await tester.pump();

    expect(find.byType(UiSkeletonBlock), findsWidgets);
    expect(find.text('Activity'), findsOneWidget);

    store.finishInitialization();
    await tester.pumpAndSettle();
    expect(find.text('No activity recorded yet'), findsOneWidget);
  });

  testWidgets('Activity renders canonical session, readiness, and form history',
      (tester) async {
    final store = _FakeTrainingStore(
      sessions: [
        {
          'id': 'session-1',
          'name': 'Strength session',
          'date': DateTime(2026, 12, 17, 8).toIso8601String(),
          'finished': true,
          'abandoned': false,
          'snapshot': [
            {'exerciseId': 'squat', 'name': 'Squat'}
          ],
        },
        {
          'id': 'session-2',
          'name': 'Abandoned session',
          'date': DateTime(2026, 12, 16, 8).toIso8601String(),
          'finished': false,
          'abandoned': true,
        },
      ],
      readiness: [
        _score(72, DateTime.utc(2026, 12, 17)),
        _score(null, DateTime.utc(2026, 12, 16)),
      ],
      forms: [
        {
          'id': 'form-1',
          'exerciseName': 'Squat',
          'issue': 'knee tracking',
          'correction': 'Track knees over toes',
          'severity': 'warning',
          'recordedAt': DateTime(2026, 12, 17, 9).toIso8601String(),
        },
      ],
    );
    await tester.pumpWidget(_activityApp(store));
    await tester.pumpAndSettle();

    expect(find.text('Local Mode'), findsOneWidget);
    expect(find.text('Health Connect Disconnected'), findsOneWidget);
    expect(find.text('Completed sessions'), findsOneWidget);
    expect(find.text('Readiness days'), findsOneWidget);
    expect(find.text('Form checks'), findsOneWidget);
    expect(find.text('5 local history records'), findsOneWidget);
    // The history is intentionally scrollable below the summary and filters.
    await tester.scrollUntilVisible(find.text('Strength session'), 400);
    expect(find.text('Strength session'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Readiness · 72'), 400);
    expect(find.text('Readiness · 72'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Readiness · —'), 400);
    expect(find.text('Readiness · —'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Squat · knee tracking'), 400);
    expect(find.text('Squat · knee tracking'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 4000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sessions'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Strength session'), 400);
    expect(find.text('Strength session'), findsOneWidget);
    expect(find.text('Readiness · 72'), findsNothing);

    await tester.tap(find.text('Readiness'));
    await tester.pumpAndSettle();
    expect(find.text('Readiness · 72'), findsOneWidget);
    expect(find.text('Strength session'), findsNothing);
    await tester.scrollUntilVisible(find.text('Readiness · —'), 400);
    expect(find.text('Readiness · —'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 4000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Form Checks'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Squat · knee tracking'), 400);
    expect(find.text('Squat · knee tracking'), findsOneWidget);
    expect(find.text('Readiness · 72'), findsNothing);
  });

  testWidgets('Activity empty state explains local and health connection state',
      (tester) async {
    await tester.pumpWidget(_activityApp(_FakeTrainingStore()));
    await tester.pumpAndSettle();

    expect(find.text('No activity recorded yet'), findsOneWidget);
    expect(find.text('Health Connect Disconnected'), findsOneWidget);
    expect(find.text('Local Mode'), findsOneWidget);
    expect(find.text('Browse workouts'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('Activity initialization error retries the canonical store',
      (tester) async {
    final store = _FakeTrainingStore(failFirstInitialization: true);
    await tester.pumpWidget(_activityApp(store));
    await tester.pumpAndSettle();

    expect(find.text('Activity unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No activity recorded yet'), findsOneWidget);
  });
}

Widget _activityApp(_FakeTrainingStore store) => MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuthProvider()),
        ChangeNotifierProvider<TrainingStore>.value(value: store),
        ChangeNotifierProvider<HealthProvider>.value(
            value: _FakeHealthProvider()),
        ChangeNotifierProvider<WorkoutProvider>(
            create: (_) => WorkoutProvider(trainingStore: store)),
      ],
      child: const MaterialApp(home: ProgressScreen()),
    );

ReadinessScore _score(int? score, DateTime date) => ReadinessScore(
      date: date,
      score: score,
      hrv: score == null ? null : 48,
      restingHr: score == null ? null : 61,
      sleepHours: score == null ? null : 7.2,
      stressLevel: null,
      recoveryQuality: null,
      recommendation: score == null ? '' : 'Moderate training',
      signalsUsed: score == null ? const [] : const ['HRV', 'Sleep'],
      signalsMissing: score == null ? const ['HRV', 'Sleep'] : const ['Stress'],
    );

class _FakeAuthProvider extends AuthProvider {
  _FakeAuthProvider() : super(firebaseAvailable: false);

  @override
  UserProfile? get user => UserProfile(
        id: 'offline_demo_activity',
        email: 'activity@example.test',
        displayName: 'Activity Tester',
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

  @override
  bool get restoring => false;

  @override
  bool get isLoading => false;

  @override
  bool get isDemoMode => true;
}

class _FakeHealthProvider extends HealthProvider {
  @override
  bool get isConnected => false;
}

class _FakeTrainingStore extends TrainingStore {
  _FakeTrainingStore({
    this.sessions = const [],
    this.readiness = const [],
    this.forms = const [],
    this.delayInitialization = false,
    this.failFirstInitialization = false,
  });

  final List<Record> sessions;
  final List<ReadinessScore> readiness;
  final List<Record> forms;
  final bool delayInitialization;
  final bool failFirstInitialization;
  bool _failed = false;
  Completer<void>? _initialization;

  void finishInitialization() => _initialization?.complete();

  @override
  Future<void> initialize(String userId) async {
    if (failFirstInitialization && !_failed) {
      _failed = true;
      throw StateError('Temporary local database error');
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
  List<Record> rows(String kind) => switch (kind) {
        'session' => sessions,
        'form_event' => forms,
        _ => const [],
      };

  @override
  List<ReadinessScore> readinessHistory({int? limit}) =>
      limit == null ? readiness : readiness.take(limit).toList(growable: false);

  @override
  List<Record> formHistory({String? sessionId, int limit = 100}) => forms
      .where((event) => sessionId == null || event['sessionId'] == sessionId)
      .take(limit)
      .toList(growable: false);

  @override
  List<Record> sets(Record session) => const [];
}
