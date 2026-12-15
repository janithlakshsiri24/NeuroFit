import '../utils/json_helpers.dart';

class ReadinessScore {
  final DateTime date;
  final int? score;
  final double? hrv;
  final int? restingHr;
  final double? sleepHours;
  final int? stressLevel;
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
    required this.recoveryQuality,
    required this.recommendation,
    this.signalsUsed = const [],
    this.signalsMissing = const [],
  });

  String get category {
    if (score == null) return 'Unavailable';
    if (score! >= 80) return 'Optimal';
    if (score! >= 60) return 'Moderate';
    if (score! >= 40) return 'Low';
    return 'Rest';
  }

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'score': score,
        'hrv': hrv,
        'restingHr': restingHr,
        'sleepHours': sleepHours,
        'stressLevel': stressLevel,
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
