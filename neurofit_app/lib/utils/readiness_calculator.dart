import '../models/readiness_score.dart';

// Keep these thresholds aligned with backend ReadinessEngine.
ReadinessScore calculateLocalReadiness({
  required double? hrv,
  required int? restingHr,
  required double? sleepHours,
  required int? stress,
  double? activeCalories,
  required DateTime date,
}) {
  final components = <double>[
    if (hrv != null) _hrvScore(hrv),
    if (sleepHours != null) _sleepScore(sleepHours),
    if (stress != null) _stressScore(stress),
  ];
  final present = <String>[
    if (hrv != null) 'hrv',
    if (sleepHours != null) 'sleep',
    if (stress != null) 'stress',
    if (restingHr != null) 'resting_hr',
    if (activeCalories != null) 'active_calories',
  ];
  const signalOrder = [
    'hrv',
    'sleep',
    'stress',
    'resting_hr',
    'active_calories'
  ];
  final missing =
      signalOrder.where((signal) => !present.contains(signal)).toList();
  if (components.isEmpty) {
    return ReadinessScore(
      date: date,
      score: null,
      hrv: hrv,
      restingHr: restingHr,
      sleepHours: sleepHours,
      stressLevel: stress,
      activeCalories: activeCalories,
      recoveryQuality: null,
      recommendation: 'Not enough biometric data to calculate readiness.',
      signalsUsed: const [],
      signalsMissing: missing,
    );
  }

  var recovery = components.reduce((a, b) => a + b) / components.length;
  if (restingHr != null && restingHr > 75) {
    recovery *= 0.8;
  } else if (restingHr != null && restingHr > 65) {
    recovery *= 0.9;
  }
  // Active energy is a coarse training-load proxy. Apply a small bounded
  // recovery penalty only when measured; do not infer zero when unavailable.
  if (activeCalories != null) {
    recovery *= activeCalories >= 1000
        ? 0.80
        : activeCalories >= 700
            ? 0.90
            : activeCalories >= 400
                ? 0.95
                : 1.0;
  }
  recovery = recovery.clamp(0.0, 100.0);
  final score = _roundHalfEven(recovery);
  final recommendation = score >= 80 && sleepHours != null && sleepHours >= 7
      ? 'Excellent recovery! Ready for high-intensity training.'
      : score >= 60
          ? 'Good readiness. Moderate workout recommended today.'
          : score >= 40
              ? 'Low energy. Light activity or mobility work suggested.'
              : 'Focus on recovery. Rest or gentle stretching today.';
  return ReadinessScore(
    date: date,
    score: score,
    hrv: hrv,
    restingHr: restingHr,
    sleepHours: sleepHours,
    stressLevel: stress,
    activeCalories: activeCalories,
    recoveryQuality: _roundHalfEven(recovery * 10) / 10,
    recommendation: recommendation,
    signalsUsed: present,
    signalsMissing: missing,
  );
}

double _hrvScore(double value) {
  if (value <= 0) return 50;
  if (value >= 70) return 90;
  if (value >= 50) return 70;
  if (value >= 30) return 50;
  return 30;
}

double _sleepScore(double hours) {
  if (hours <= 0) return 40;
  if (hours >= 8) return 90;
  if (hours >= 6) return 70;
  if (hours >= 5) return 50;
  return 30;
}

double _stressScore(int level) {
  if (level <= 30) return 85;
  if (level <= 50) return 60;
  if (level <= 70) return 40;
  return 20;
}

// Python round uses ties-to-even, including scores such as 76.5.
int _roundHalfEven(double value) {
  final lower = value.floor();
  if (value - lower == 0.5) return lower.isEven ? lower : lower + 1;
  return value.round();
}
