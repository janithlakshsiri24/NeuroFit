import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/config/routes.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/models/user_profile.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/health_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/screens/neurofit_shell.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('main destinations share one persistent five-slot shell',
      (tester) async {
    final store = _ShellTrainingStore();
    await tester.pumpWidget(_shellApp(store));
    await tester.pumpAndSettle();

    expect(find.byType(UiFloatingTabBar), findsOneWidget);
    final bar = find.byType(UiFloatingTabBar);
    for (final label in ['Home', 'Workouts', 'Activity', 'Profile']) {
      expect(
          find.descendant(of: bar, matching: find.text(label)), findsOneWidget);
    }
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.add_rounded)),
        findsOneWidget);

    await _tapTab(tester, 'Workouts');
    expect(find.text('Your training'), findsOneWidget);
    expect(find.byType(UiFloatingTabBar), findsOneWidget);

    await _tapTab(tester, 'Activity');
    expect(find.text('Activity'), findsWidgets);
    expect(find.byType(UiFloatingTabBar), findsOneWidget);

    await _tapTab(tester, 'Profile');
    expect(find.text('Fitness goals'), findsOneWidget);
    expect(find.byType(UiFloatingTabBar), findsOneWidget);
  });

  testWidgets('center plus opens the Vision Coach route directly',
      (tester) async {
    final store = _ShellTrainingStore();
    await tester.pumpWidget(_shellApp(store));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(
      of: find.byType(UiFloatingTabBar),
      matching: find.byIcon(Icons.add_rounded),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Vision Coach route'), findsOneWidget);
    expect(find.byType(UiFloatingTabBar), findsNothing);
  });
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
      of: find.byType(UiFloatingTabBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

Widget _shellApp(_ShellTrainingStore store) => MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _ShellAuthProvider()),
        ChangeNotifierProvider<HealthProvider>.value(
            value: _ShellHealthProvider()),
        ChangeNotifierProvider<TrainingStore>.value(value: store),
        ChangeNotifierProvider<WorkoutProvider>.value(
          value: _ShellWorkoutProvider(store),
        ),
      ],
      child: MaterialApp(
        home: const NeuroFitShell(),
        routes: {
          AppRoutes.visionCoach: (_) => const Scaffold(
                body: Center(child: Text('Vision Coach route')),
              ),
        },
      ),
    );

class _ShellAuthProvider extends AuthProvider {
  _ShellAuthProvider() : super(firebaseAvailable: false);

  @override
  UserProfile? get user => UserProfile(
        id: TrainingStore.offlineAccountId,
        email: 'shell@example.test',
        displayName: 'Shell Athlete',
        age: 28,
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

class _ShellHealthProvider extends HealthProvider {
  @override
  bool get isConnected => false;

  @override
  bool get isLoading => false;

  @override
  ReadinessScore? get readinessScore => null;

  @override
  String get connectionStatus => 'Health Connect is disconnected.';

  @override
  Future<void> initialize({String? userId}) async {}

  @override
  Future<void> fetchBiometricHistory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {}
}

class _ShellWorkoutProvider extends WorkoutProvider {
  _ShellWorkoutProvider(TrainingStore store) : super(trainingStore: store);

  @override
  bool get isLoading => false;
}

class _ShellTrainingStore extends TrainingStore {
  @override
  Future<void> initialize(String userId) async {
    uid = userId;
    ready = true;
    notifyListeners();
  }

  @override
  List<Record> rows(String kind) => const [];

  @override
  List<ReadinessScore> readinessHistory({int? limit}) => const [];

  @override
  List<Record> formHistory({String? sessionId, int limit = 100}) => const [];

  @override
  Future<void> autoSync() async {}
}
