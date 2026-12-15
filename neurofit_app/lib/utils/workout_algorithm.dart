class WorkoutAlgorithm {
  static String recommendWorkoutType(int readinessScore) {
    if (readinessScore >= 80) return 'high_intensity';
    if (readinessScore >= 60) return 'moderate';
    if (readinessScore >= 40) return 'light';
    return 'recovery';
  }

  static int calculateOptimalDuration(int readinessScore) {
    if (readinessScore >= 80) return 60;
    if (readinessScore >= 60) return 45;
    if (readinessScore >= 40) return 30;
    return 20;
  }

  static double calculateTargetHeartRate(int readinessScore, int age) {
    final maxHr = 220 - age;
    if (readinessScore >= 80) return maxHr * 0.8;
    if (readinessScore >= 60) return maxHr * 0.7;
    if (readinessScore >= 40) return maxHr * 0.6;
    return maxHr * 0.5;
  }

  static String generateRecommendation(
      int readinessScore, double hrv, int sleepHours) {
    if (readinessScore >= 80 && sleepHours >= 7) {
      return 'Excellent recovery! Ready for high-intensity training.';
    } else if (readinessScore >= 60) {
      return 'Good readiness. Moderate workout recommended today.';
    } else if (readinessScore >= 40) {
      return 'Low energy. Light activity or mobility work suggested.';
    } else {
      return 'Focus on recovery. Rest or gentle stretching today.';
    }
  }
}
