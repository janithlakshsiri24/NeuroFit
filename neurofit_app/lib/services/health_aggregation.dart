/// Pure aggregation of health-platform samples.
///
/// The readiness pipeline needs more than the three signals the app first
/// read. The proposal asks for heart-rate variability, resting heart rate,
/// sleep *stage* distribution, respiratory rate and active energy, plus two
/// derived measures: a seven-day HRV trend and a resting-heart-rate deviation
/// from baseline.
///
/// None of that logic needs Health Connect, a device or a permission grant, so
/// it lives here on a neutral [HealthSample] rather than inside
/// `HealthConnectService`. That keeps it testable on a desktop test VM, which
/// is the only place this project can currently run tests at all.
///
/// Every signal is optional. A signal that the platform does not supply is
/// reported in `signalsMissing` and never substituted with a default, because
/// a plausible-looking invented value is worse than a declared gap.
library;

import 'dart:math' as math;

/// The signals the app reads, independent of the platform's own enum.
enum HealthSignal {
  hrv,
  heartRate,
  restingHeartRate,
  sleepAsleep,
  sleepDeep,
  sleepRem,
  sleepLight,
  sleepAwake,
  respiratoryRate,
  activeEnergy,
}

/// Canonical names used in `signalsUsed` / `signalsMissing`, matching the
/// backend's vocabulary where one already exists.
const Map<HealthSignal, String> healthSignalNames = {
  HealthSignal.hrv: 'hrv',
  HealthSignal.heartRate: 'heart_rate',
  HealthSignal.restingHeartRate: 'resting_hr',
  HealthSignal.sleepAsleep: 'sleep',
  HealthSignal.sleepDeep: 'sleep_deep',
  HealthSignal.sleepRem: 'sleep_rem',
  HealthSignal.sleepLight: 'sleep_light',
  HealthSignal.sleepAwake: 'sleep_awake',
  HealthSignal.respiratoryRate: 'respiratory_rate',
  HealthSignal.activeEnergy: 'active_energy',
};

/// One reading from the health platform, reduced to what aggregation needs.
class HealthSample {
  final HealthSignal signal;

  /// Instantaneous value. Null for pure interval samples such as sleep stages.
  final double? value;
  final DateTime from;
  final DateTime to;

  const HealthSample({
    required this.signal,
    required this.from,
    required this.to,
    this.value,
  });

  /// Whole minutes the sample covers; zero when it is not a real interval.
  int get minutes => to.isAfter(from) ? to.difference(from).inMinutes : 0;
}

/// Everything a single day's samples yield.
class BiometricAggregate {
  final DateTime timestamp;

  /// The most recent HRV reading by timestamp.
  ///
  /// This used to be whichever HRV point happened to be iterated last, which
  /// is not the same thing and is not the latest reading.
  final double? hrv;
  final double? heartRate;
  final double? restingHeartRate;
  final int? sleepMinutes;
  final int deepSleepMinutes;
  final int remSleepMinutes;
  final int lightSleepMinutes;
  final int awakeMinutes;
  final double? respiratoryRate;
  final double? activeEnergyKcal;
  final List<String> signalsUsed;
  final List<String> signalsMissing;

  const BiometricAggregate({
    required this.timestamp,
    required this.hrv,
    required this.heartRate,
    required this.restingHeartRate,
    required this.sleepMinutes,
    required this.deepSleepMinutes,
    required this.remSleepMinutes,
    required this.lightSleepMinutes,
    required this.awakeMinutes,
    required this.respiratoryRate,
    required this.activeEnergyKcal,
    required this.signalsUsed,
    required this.signalsMissing,
  });

  /// True when the platform returned nothing usable.
  bool get isEmpty => signalsUsed.isEmpty;

  double? get sleepHours =>
      sleepMinutes != null && sleepMinutes! > 0 ? sleepMinutes! / 60.0 : null;

  /// Total staged sleep. Stages are reported separately from [sleepMinutes]
  /// because a platform may supply one, the other, or both.
  int? get stagedSleepMinutes {
    if (deepSleepMinutes == 0 &&
        remSleepMinutes == 0 &&
        lightSleepMinutes == 0) {
      return null;
    }
    return deepSleepMinutes + remSleepMinutes + lightSleepMinutes;
  }

  /// Share of staged sleep spent in deep sleep, 0..1, or null when unknown.
  double? get deepSleepShare {
    final total = stagedSleepMinutes;
    return total != null && total > 0 ? deepSleepMinutes / total : null;
  }

  /// Share of staged sleep spent in REM, 0..1, or null when unknown.
  double? get remSleepShare {
    final total = stagedSleepMinutes;
    return total != null && total > 0 ? remSleepMinutes / total : null;
  }
}

/// Reduce one window of samples to a single [BiometricAggregate].
///
/// Instantaneous signals are averaged, except HRV, which takes the latest
/// reading, and active energy, which is summed. Interval signals accumulate
/// whole minutes.
BiometricAggregate aggregateHealthSamples(
  Iterable<HealthSample> samples, {
  required DateTime fallbackTimestamp,
}) {
  final sums = <HealthSignal, double>{};
  final counts = <HealthSignal, int>{};
  final minutes = <HealthSignal, int>{};
  final seen = <HealthSignal>{};

  double? hrv;
  DateTime? hrvAt;
  DateTime? latest;

  for (final sample in samples) {
    switch (sample.signal) {
      case HealthSignal.hrv:
        final value = sample.value;
        if (value == null) break;
        // Latest by timestamp, not last encountered.
        if (hrvAt == null || !sample.to.isBefore(hrvAt)) {
          hrv = value;
          hrvAt = sample.to;
        }
        seen.add(sample.signal);
      case HealthSignal.heartRate:
      case HealthSignal.restingHeartRate:
      case HealthSignal.respiratoryRate:
      case HealthSignal.activeEnergy:
        final value = sample.value;
        if (value == null) break;
        sums[sample.signal] = (sums[sample.signal] ?? 0) + value;
        counts[sample.signal] = (counts[sample.signal] ?? 0) + 1;
        seen.add(sample.signal);
      case HealthSignal.sleepAsleep:
      case HealthSignal.sleepDeep:
      case HealthSignal.sleepRem:
      case HealthSignal.sleepLight:
      case HealthSignal.sleepAwake:
        final span = sample.minutes;
        if (span <= 0) break;
        minutes[sample.signal] = (minutes[sample.signal] ?? 0) + span;
        seen.add(sample.signal);
    }
    if (latest == null || sample.to.isAfter(latest)) latest = sample.to;
  }

  double? mean(HealthSignal signal) {
    final count = counts[signal] ?? 0;
    return count > 0 ? sums[signal]! / count : null;
  }

  final used = <String>[];
  final missing = <String>[];
  for (final signal in HealthSignal.values) {
    (seen.contains(signal) ? used : missing).add(healthSignalNames[signal]!);
  }

  return BiometricAggregate(
    timestamp: latest ?? fallbackTimestamp,
    hrv: hrv,
    heartRate: mean(HealthSignal.heartRate),
    restingHeartRate: mean(HealthSignal.restingHeartRate),
    sleepMinutes: seen.contains(HealthSignal.sleepAsleep)
        ? minutes[HealthSignal.sleepAsleep]
        : null,
    deepSleepMinutes: minutes[HealthSignal.sleepDeep] ?? 0,
    remSleepMinutes: minutes[HealthSignal.sleepRem] ?? 0,
    lightSleepMinutes: minutes[HealthSignal.sleepLight] ?? 0,
    awakeMinutes: minutes[HealthSignal.sleepAwake] ?? 0,
    respiratoryRate: mean(HealthSignal.respiratoryRate),
    // Energy is a total over the window, not an average of its parts.
    activeEnergyKcal: (counts[HealthSignal.activeEnergy] ?? 0) > 0
        ? sums[HealthSignal.activeEnergy]
        : null,
    signalsUsed: List.unmodifiable(used),
    signalsMissing: List.unmodifiable(missing),
  );
}

/// The two derived recovery measures the proposal's readiness formula expects.
class RecoveryTrends {
  /// Mean of the daily HRV means over the baseline window, excluding the most
  /// recent day, which is what the latest reading is compared against.
  final double? hrvBaseline;
  final double? hrvLatest;

  /// Percentage change of [hrvLatest] against [hrvBaseline]. Negative means
  /// HRV has fallen relative to baseline, which is the direction that matters.
  final double? hrvTrendPercent;
  final double? restingHrBaseline;
  final double? restingHrLatest;

  /// Beats per minute above baseline. Positive means an elevated resting
  /// heart rate, the classic early sign of incomplete recovery.
  final double? restingHrDeviation;

  /// Distinct days of HRV data found in the window, baseline plus latest.
  final int hrvDays;
  final int restingHrDays;
  final List<String> signalsMissing;

  const RecoveryTrends({
    required this.hrvBaseline,
    required this.hrvLatest,
    required this.hrvTrendPercent,
    required this.restingHrBaseline,
    required this.restingHrLatest,
    required this.restingHrDeviation,
    required this.hrvDays,
    required this.restingHrDays,
    required this.signalsMissing,
  });

  bool get isEmpty => hrvLatest == null && restingHrLatest == null;
}

/// Derive the seven-day HRV trend and the resting-heart-rate deviation.
///
/// Samples are first collapsed to one mean per calendar day, so a device that
/// reports once an hour does not outweigh one that reports once a night. The
/// most recent day is the comparison point; the days before it are the
/// baseline. With fewer than two days of a signal there is no baseline, and
/// the trend is reported as unknown rather than as zero.
RecoveryTrends computeRecoveryTrends({
  required Iterable<HealthSample> samples,
  required DateTime now,
  int windowDays = 7,
}) {
  final earliest = DateTime.utc(now.year, now.month, now.day)
      .subtract(Duration(days: windowDays - 1));

  Map<DateTime, List<double>> daily(HealthSignal signal) {
    final byDay = <DateTime, List<double>>{};
    for (final sample in samples) {
      if (sample.signal != signal) continue;
      final value = sample.value;
      if (value == null) continue;
      final at = sample.to.toUtc();
      final day = DateTime.utc(at.year, at.month, at.day);
      if (day.isBefore(earliest)) continue;
      (byDay[day] ??= <double>[]).add(value);
    }
    return byDay;
  }

  /// (latest day mean, baseline mean of the earlier days, distinct days).
  (double?, double?, int) split(HealthSignal signal) {
    final byDay = daily(signal);
    if (byDay.isEmpty) return (null, null, 0);
    final days = byDay.keys.toList()..sort();
    final latestDay = days.last;
    double meanOf(Iterable<double> values) =>
        values.reduce((a, b) => a + b) / values.length;
    final latest = meanOf(byDay[latestDay]!);
    final earlier = days.where((d) => d != latestDay).toList();
    if (earlier.isEmpty) return (latest, null, days.length);
    final baseline = meanOf(earlier.map((d) => meanOf(byDay[d]!)));
    return (latest, baseline, days.length);
  }

  final (hrvLatest, hrvBaseline, hrvDays) = split(HealthSignal.hrv);
  final (rhrLatest, rhrBaseline, rhrDays) =
      split(HealthSignal.restingHeartRate);

  double? trend;
  if (hrvLatest != null && hrvBaseline != null && hrvBaseline > 0) {
    trend = (hrvLatest - hrvBaseline) / hrvBaseline * 100;
    // Keep one decimal; the inputs do not justify more precision.
    trend = (trend * 10).roundToDouble() / 10;
  }

  double? deviation;
  if (rhrLatest != null && rhrBaseline != null) {
    deviation = (rhrLatest - rhrBaseline);
    deviation = (deviation * 10).roundToDouble() / 10;
  }

  final missing = <String>[
    if (hrvLatest == null) healthSignalNames[HealthSignal.hrv]!,
    if (rhrLatest == null) healthSignalNames[HealthSignal.restingHeartRate]!,
    if (trend == null) 'hrv_trend',
    if (deviation == null) 'resting_hr_deviation',
  ];

  return RecoveryTrends(
    hrvBaseline: hrvBaseline,
    hrvLatest: hrvLatest,
    hrvTrendPercent: trend,
    restingHrBaseline: rhrBaseline,
    restingHrLatest: rhrLatest,
    restingHrDeviation: deviation,
    hrvDays: math.min(hrvDays, windowDays),
    restingHrDays: math.min(rhrDays, windowDays),
    signalsMissing: List.unmodifiable(missing),
  );
}
