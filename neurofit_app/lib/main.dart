import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/health_provider.dart';
import 'providers/workout_provider.dart';
import 'providers/vision_coach_provider.dart';
import 'providers/habit_provider.dart';
import 'app.dart';
import 'training/training_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseInitialized = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseInitialized = true;
  } catch (_) {
    firebaseInitialized = false;
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(firebaseAvailable: firebaseInitialized),
        ),
        // TrainingStore is registered before its dependants: it is the
        // canonical store for sessions and readiness alike.
        ChangeNotifierProvider(create: (_) => TrainingStore()),
        ChangeNotifierProvider(
          create: (context) =>
              HealthProvider(trainingStore: context.read<TrainingStore>()),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              WorkoutProvider(trainingStore: context.read<TrainingStore>()),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              VisionCoachProvider(trainingStore: context.read<TrainingStore>()),
        ),
        ChangeNotifierProvider(create: (_) => HabitProvider()),
      ],
      child: const NeuroFitApp(),
    ),
  );
}
