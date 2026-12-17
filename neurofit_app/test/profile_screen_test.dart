import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/models/user_profile.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/health_provider.dart';
import 'package:neurofit_app/screens/profile_screen.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets(
      'profile shows a loading skeleton while TrainingStore initializes',
      (tester) async {
    final store = _FakeTrainingStore(delayInitialization: true);
    await tester.pumpWidget(_profileApp(
      auth: _FakeAuthProvider(_profile()),
      store: store,
    ));

    expect(find.byType(UiSkeletonBlock), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.byType(NeuroFitProfileScreen), findsOneWidget);

    store.finishInitialization();
    await tester.pumpAndSettle();
    expect(find.text('Fitness goals'), findsOneWidget);
  });

  testWidgets('profile renders real TrainingStore counts and account states',
      (tester) async {
    final store = _FakeTrainingStore(
      sessions: [
        {'finished': true, 'date': DateTime.now().toIso8601String()},
        {'finished': true, 'abandoned': true},
        {'finished': false},
      ],
      readiness: [
        ReadinessScore(
          date: DateTime.utc(2026, 12, 16),
          score: 72,
          hrv: 55,
          restingHr: 60,
          sleepHours: 7,
          stressLevel: null,
          recoveryQuality: null,
          recommendation: 'Moderate training',
        ),
      ],
      forms: [
        {'issue': 'depth'},
        {'issue': 'alignment'},
      ],
    );
    await tester.pumpWidget(_profileApp(
      auth: _FakeAuthProvider(_profile()),
      store: store,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Local Offline Mode'), findsOneWidget);
    expect(find.text('Health Connect Unavailable'), findsOneWidget);
    expect(find.text('Endurance'), findsOneWidget);
    expect(find.text('Completed sessions'), findsOneWidget);
    expect(find.text('Readiness days'), findsOneWidget);
    expect(find.text('Form checks'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Privacy & data'), findsOneWidget);
    expect(find.text('Design Gallery'), findsOneWidget);
  });

  testWidgets('offline Profile can select an explicitly simulated wearable',
      (tester) async {
    await tester.pumpWidget(_profileApp(
      auth: _FakeAuthProvider(_profile()),
      store: _FakeTrainingStore(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Simulate Wearable Source'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<WearableDemoPreset?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garmin Recovery').last);
    await tester.pumpAndSettle();

    expect(find.text('Simulated Demo Data'), findsOneWidget);
    expect(find.text('Demo readiness: 40'), findsOneWidget);
  });

  testWidgets('profile shows an empty state when no account profile exists',
      (tester) async {
    await tester.pumpWidget(_profileApp(
      auth: _FakeAuthProvider(null),
      store: _FakeTrainingStore(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No profile is signed in'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('profile error state retries local history initialization',
      (tester) async {
    final store = _FakeTrainingStore(failFirstInitialization: true);
    await tester.pumpWidget(_profileApp(
      auth: _FakeAuthProvider(_profile()),
      store: store,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Profile unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Fitness goals'), findsOneWidget);
  });
}

Widget _profileApp(
        {required AuthProvider auth, required _FakeTrainingStore store}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<TrainingStore>.value(value: store),
        ChangeNotifierProvider<HealthProvider>(create: (_) => HealthProvider()),
      ],
      child: const MaterialApp(home: NeuroFitProfileScreen()),
    );

UserProfile _profile() => UserProfile(
      id: TrainingStore.offlineAccountId,
      email: 'athlete@example.test',
      displayName: 'Taylor Fit',
      age: 30,
      gender: 'unspecified',
      heightCm: 170,
      weightKg: 68,
      fitnessGoal: 'endurance',
      workoutDaysPerWeek: 3,
      activityLevel: 'moderate',
      experienceLevel: 'beginner',
      isOnboardingComplete: true,
      createdAt: DateTime.utc(2026),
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
      throw StateError('Storage temporarily unavailable');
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
  List<ReadinessScore> readinessHistory({int? limit}) => readiness;

  @override
  List<Record> formHistory({String? sessionId, int limit = 100}) => forms;
}
