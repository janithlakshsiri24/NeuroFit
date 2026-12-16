import 'package:flutter/material.dart';
import '../training/training_screen.dart';
import '../screens/auth/session_gate.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/neurofit_shell.dart';
import '../screens/vision_coach_hud.dart';
import '../screens/workout/workout_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/profile/goals_screen.dart';
import '../screens/profile/privacy_controls_screen.dart';

import '../screens/coach/ai_coach_screen.dart';
import '../screens/onboarding/welcome_screen.dart';
import '../screens/calendar/calendar_screen.dart';
import '../screens/design_gallery_screen.dart';

class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String calendar = '/calendar';
  static const String workout = '/workout';
  static const String visionCoach = '/vision-coach';
  static const String aiCoach = '/ai-coach';
  static const String profile = '/profile';
  static const String goals = '/goals';
  static const String training = '/training';
  static const String session = '/session';
  static const String designGallery = '/design-gallery';

  static Map<String, WidgetBuilder> get routes => {
        welcome: (_) => const WelcomeScreen(),
        login: (_) => const LoginScreen(),
        register: (_) => const RegisterScreen(),
        onboarding: (_) => const RequireAccount(child: OnboardingScreen()),
        home: (context) {
          final initialTab =
              ModalRoute.of(context)?.settings.arguments as int? ?? 0;
          return RequireAccount(child: NeuroFitShell(initialTab: initialTab));
        },
        calendar: (_) => const RequireAccount(child: CalendarScreen()),
        workout: (_) => const RequireAccount(child: WorkoutScreen()),
        visionCoach: (_) => const RequireAccount(child: VisionCoachHud()),
        aiCoach: (_) => const RequireAccount(child: AICoachScreen()),
        profile: (_) => const RequireAccount(child: NeuroFitProfileScreen()),
        goals: (_) => const RequireAccount(child: GoalsScreen()),
        training: (_) => const RequireAccount(child: TrainingScreen()),
        session: (_) => const SessionGate(),
        designGallery: (_) => const DesignGalleryScreen(),
        '/account-security': (_) =>
            const RequireAccount(child: AccountSecurityScreen()),
        '/privacy': (_) => const RequireAccount(child: PrivacyControlsScreen()),
      };
}
