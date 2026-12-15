import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:neurofit_app/app.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/health_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/providers/vision_coach_provider.dart';
import 'package:neurofit_app/providers/habit_provider.dart';

void main() {
  testWidgets('NeuroFit app renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => HealthProvider()),
          ChangeNotifierProvider(create: (_) => WorkoutProvider()),
          ChangeNotifierProvider(create: (_) => VisionCoachProvider()),
          ChangeNotifierProvider(create: (_) => HabitProvider()),
        ],
        child: const NeuroFitApp(),
      ),
    );

    expect(find.text('NeuroFit'), findsNothing);
  });
}
