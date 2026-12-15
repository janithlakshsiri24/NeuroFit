class AppConstants {
  static const String appName = 'NeuroFit';
  static const String appVersion = '1.0.0';
  static const String apiBaseUrl = String.fromEnvironment(
    'NEUROFIT_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );
  static const String youtubeApiKey = String.fromEnvironment('YOUTUBE_API_KEY');
  static const int readinessRefreshIntervalMinutes = 15;
  static const int maxBiometricHistoryDays = 30;
  static const int defaultWorkoutDurationMinutes = 45;
  static const int minReadinessForHighIntensity = 80;
  static const int minReadinessForModerate = 60;
  static const int minReadinessForLight = 40;

  static const Map<String, Map<String, dynamic>> exerciseLibrary = {
    'push_up': {
      'name': 'Push Up',
      'muscleGroup': 'Chest',
      'difficulty': 'Beginner',
      'formTips': [
        'Keep your body in a straight line',
        'Lower until chest nearly touches ground',
        'Keep elbows at 45 degrees to your body',
      ],
    },
    'squat': {
      'name': 'Bodyweight Squat',
      'muscleGroup': 'Legs',
      'difficulty': 'Beginner',
      'formTips': [
        'Keep weight in your heels',
        'Knees should track over toes',
        'Keep chest up and back straight',
      ],
    },
    'plank': {
      'name': 'Plank',
      'muscleGroup': 'Core',
      'difficulty': 'Beginner',
      'formTips': [
        'Keep your body in a straight line',
        'Engage your core and glutes',
        'Don\'t let your hips sag',
      ],
    },
    'lunges': {
      'name': 'Lunges',
      'muscleGroup': 'Legs',
      'difficulty': 'Intermediate',
      'formTips': [
        'Keep front knee aligned with ankle',
        'Keep torso upright',
        'Step far enough to create 90-degree angles',
      ],
    },
    'dumbbell_row': {
      'name': 'Dumbbell Row',
      'muscleGroup': 'Back',
      'difficulty': 'Intermediate',
      'formTips': [
        'Keep back flat throughout movement',
        'Pull elbow toward ceiling',
        'Squeeze shoulder blade at the top',
      ],
    },
  };
}
