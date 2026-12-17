import '../utils/json_helpers.dart';

class ReadinessScore {
  final DateTime date;
  final int? score;
  final double? hrv;
  final int? restingHr;
  final double? sleepHours;
  final int? stressLevel;
  final double? activeCalories;
  final double? recoveryQuality;
  final String recommendation;
  final List<String> signalsUsed;
  final List<String> signalsMissing;

  ReadinessScore({
    required this.date,
    required this.score,
    required this.hrv,
    required this.restingHr,
    required this.sleepHours,
    required this.stressLevel,
    this.activeCalories,
    required this.recoveryQuality,
    required this.recommendation,
    this.signalsUsed = const [],
    this.signalsMissing = const [],
  });

  /// Display label for the readiness band, named as in the project proposal
  /// (Optimal, Moderate, Compromised, Critical Recovery).
  String get category {
    if (score == null) return 'Unavailable';
    if (score! >= 80) return 'Optimal';
    if (score! >= 60) return 'Moderate';
    if (score! >= 40) return 'Compromised';
    return 'Critical Recovery';
  }

  /// Machine-readable form of [category]. Must stay identical to the backend
  /// `ReadinessEngine._categorize`, which is what the recorded-case fixture
  /// cross-validates the two engines against.
  String get categorySlug {
    if (score == null) return 'unavailable';
    if (score! >= 80) return 'optimal';
    if (score! >= 60) return 'moderate';
    if (score! >= 40) return 'compromised';
    return 'critical_recovery';
  }

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'score': score,
        'hrv': hrv,
        'restingHr': restingHr,
        'sleepHours': sleepHours,
        'stressLevel': stressLevel,
        'activeCalories': activeCalories,
        'recoveryQuality': recoveryQuality,
        'recommendation': recommendation,
        'signalsUsed': signalsUsed,
        'signalsMissing': signalsMissing,
      };

  factory ReadinessScore.fromJson(Map<String, dynamic> json) => ReadinessScore(
        date: DateTime.parse(json['date']),
        score: (json['score'] as num?)?.toInt(),
        hrv: _optionalDouble(json['hrv']),
        restingHr: _optionalInt(json['restingHr'] ?? json['resting_hr']),
        sleepHours: _optionalDouble(json['sleepHours'] ?? json['sleep_hours']),
        stressLevel: _optionalInt(json['stressLevel'] ?? json['stress_level']),
        activeCalories:
            _optionalDouble(json['activeCalories'] ?? json['active_calories']),
        recoveryQuality: _optionalDouble(
            json['recoveryQuality'] ?? json['recovery_quality']),
        recommendation: pickString(json, ['recommendation']),
        signalsUsed: _stringList(json['signalsUsed'] ?? json['signals_used']),
        signalsMissing:
            _stringList(json['signalsMissing'] ?? json['signals_missing']),
      );

  static double? _optionalDouble(dynamic value) =>
      value is num ? value.toDouble() : null;

  static int? _optionalInt(dynamic value) =>
      value is num ? value.toInt() : null;

  static List<String> _stringList(dynamic value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}
