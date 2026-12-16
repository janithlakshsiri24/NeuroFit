import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/user_profile.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/screens/workout/workout_screen.dart';
import 'package:neurofit_app/services/workout_catalog_service.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Workouts shows loading skeleton during store initialization',
      (tester) async {
    final store = _FakeTrainingStore(delayInitialization: true);
    await tester.pumpWidget(_app(store));
    await tester.pump();

    expect(find.byType(UiSkeletonBlock), findsWidgets);
    expect(find.text('Workouts'), findsOneWidget);

    store.finishInitialization();
    await tester.pumpAndSettle();
    expect(find.text('Browse plans'), findsOneWidget);
  });

  testWidgets('Workouts lists real built-in categories and user routines',
      (tester) async {
    final store = _FakeTrainingStore(
      routines: [
        {'id': 'routine-1', 'name': 'Strength A', 'weekday': 1},
      ],
      routineItems: {
        'routine-1': [
          {
            'itemId': 'item:1',
            'exerciseId': 'squat',
            'name': 'Squat',
            'order': 0
          },
        ],
      },
      sessions: [
        {
          'id': 'session-1',
          'name': 'Monday workout',
          'date': DateTime(2026, 12, 16).toIso8601String(),
          'finished': true,
        },
      ],
    );
    await tester.pumpWidget(_app(store));
    await tester.pumpAndSettle();

    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Browse plans'), findsOneWidget);
    expect(
        find.text(WorkoutCatalogService.categories.first.title), findsWidgets);

    await tester.ensureVisible(find.text('My routines'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My routines'));
    await tester.pumpAndSettle();
    expect(find.text('Strength A'), findsOneWidget);
    expect(find.text('1 exercises'), findsOneWidget);

    await tester.ensureVisible(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Monday workout'), findsOneWidget);
    expect(find.textContaining('Completed · 0 logged sets'), findsOneWidget);
  });

  testWidgets('Workouts shows an actionable empty state for routines',
      (tester) async {
    await tester.pumpWidget(_app(_FakeTrainingStore()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('My routines'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My routines'));
    await tester.pumpAndSettle();
    expect(find.text('No saved routines yet'), findsOneWidget);
    expect(find.text('Open routine builder'), findsOneWidget);
  });

  testWidgets('Workouts initialization error can be retried', (tester) async {
    final store = _FakeTrainingStore(failFirstInitialization: true);
    await tester.pumpWidget(_app(store));
    await tester.pumpAndSettle();

    expect(find.text('Workouts unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Browse plans'), findsOneWidget);
  });
}

Widget _app(_FakeTrainingStore store) {
  final auth = _FakeAuthProvider();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<TrainingStore>.value(value: store),
      ChangeNotifierProvider<WorkoutProvider>(
          create: (_) => WorkoutProvider(trainingStore: store)),
    ],
    child: const MaterialApp(home: WorkoutScreen()),
  );
}

class _FakeAuthProvider extends AuthProvider {
  _FakeAuthProvider() : super(firebaseAvailable: false);

  @override
  UserProfile? get user => UserProfile(
        id: TrainingStore.offlineAccountId,
        email: 'local@example.test',
        displayName: 'Local Athlete',
        age: 30,
        gender: 'unspecified',
        heightCm: 170,
        weightKg: 68,
        fitnessGoal: 'strength',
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

class _FakeTrainingStore extends TrainingStore {
  _FakeTrainingStore({
    this.routines = const [],
    this.sessions = const [],
    this.routineItems = const {},
    this.delayInitialization = false,
    this.failFirstInitialization = false,
  }) {
    catalog = [
      {'id': 'catalog-squat', 'name': 'Squat'},
      {'id': 'catalog-push-up', 'name': 'Push-up'},
    ];
  }

  final List<Record> routines;
  final List<Record> sessions;
  final Map<String, List<Record>> routineItems;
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
        'routine' => routines,
        'session' => sessions,
        _ => const [],
      };

  @override
  List<Record> items(Record routine) => routineItems['${routine['id']}'] ?? [];

  @override
  List<Record> sets(Record session) => const [];
}
