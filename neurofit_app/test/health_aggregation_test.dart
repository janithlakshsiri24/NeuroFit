// Proposal conformance: the biometric signal set, and the two derived recovery
// measures the proposal's readiness formula expects.
//
// The app read three signals (HRV, resting heart rate, total sleep) out of the
// larger set the proposal specifies, and took "the HRV reading" to be whichever
// point happened to be iterated last. These tests pin the wider signal set, the
// latest-not-last fix, the seven-day HRV trend and the resting-heart-rate
// deviation, and the rule that an absent signal is reported rather than
// replaced with a plausible default.
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/services/health_aggregation.dart';

HealthSample _point(HealthSignal signal, double value, DateTime at) =>
    HealthSample(signal: signal, value: value, from: at, to: at);

HealthSample _span(HealthSignal signal, DateTime from, Duration length) =>
    HealthSample(signal: signal, from: from, to: from.add(length));

final DateTime _day = DateTime.utc(2026, 5, 10, 7);

void main() {
  group('aggregating one window', () {
    test('an empty window reports every signal missing and nothing used', () {
      final result = aggregateHealthSamples(const [], fallbackTimestamp: _day);
      expect(result.isEmpty, isTrue);
      expect(result.signalsUsed, isEmpty);
      expect(result.signalsMissing, hasLength(HealthSignal.values.length));
      expect(result.signalsMissing, contains('respiratory_rate'));
      expect(result.hrv, isNull);
      expect(result.sleepMinutes, isNull);
      expect(result.sleepHours, isNull);
      expect(result.timestamp, _day);
    });

    test('HRV is the latest reading, not the last one iterated', () {
      // Deliberately out of order: the newest value is supplied first.
      final result = aggregateHealthSamples([
        _point(HealthSignal.hrv, 70, _day),
        _point(HealthSignal.hrv, 30, _day.subtract(const Duration(hours: 6))),
        _point(HealthSignal.hrv, 45, _day.subtract(const Duration(hours: 3))),
      ], fallbackTimestamp: _day);
      expect(result.hrv, 70);
    });

    test('heart rate and respiratory rate are averaged', () {
      final result = aggregateHealthSamples([
        _point(HealthSignal.heartRate, 60, _day),
        _point(HealthSignal.heartRate, 80, _day),
        _point(HealthSignal.respiratoryRate, 14, _day),
        _point(HealthSignal.respiratoryRate, 16, _day),
      ], fallbackTimestamp: _day);
      expect(result.heartRate, 70);
      expect(result.respiratoryRate, 15);
    });

    test('active energy is totalled, not averaged', () {
      final result = aggregateHealthSamples([
        _point(HealthSignal.activeEnergy, 120, _day),
        _point(HealthSignal.activeEnergy, 80, _day),
      ], fallbackTimestamp: _day);
      expect(result.activeEnergyKcal, 200);
    });

    test('sleep stages accumulate and yield their shares', () {
      final night = DateTime.utc(2026, 5, 9, 23);
      final result = aggregateHealthSamples([
        _span(HealthSignal.sleepAsleep, night, const Duration(hours: 7)),
        _span(HealthSignal.sleepDeep, night, const Duration(minutes: 90)),
        _span(HealthSignal.sleepRem, night, const Duration(minutes: 60)),
        _span(HealthSignal.sleepLight, night, const Duration(minutes: 150)),
        _span(HealthSignal.sleepAwake, night, const Duration(minutes: 20)),
      ], fallbackTimestamp: _day);
      expect(result.sleepMinutes, 420);
      expect(result.sleepHours, 7);
      expect(result.deepSleepMinutes, 90);
      expect(result.remSleepMinutes, 60);
      expect(result.lightSleepMinutes, 150);
      expect(result.awakeMinutes, 20);
      expect(result.stagedSleepMinutes, 300);
      expect(result.deepSleepShare, closeTo(0.3, 1e-9));
      expect(result.remSleepShare, closeTo(0.2, 1e-9));
    });

    test('sleep shares are unknown when no stages were supplied', () {
      final result = aggregateHealthSamples([
        _span(HealthSignal.sleepAsleep, _day, const Duration(hours: 6)),
      ], fallbackTimestamp: _day);
      expect(result.sleepMinutes, 360);
      expect(result.deepSleepShare, isNull);
      expect(result.remSleepShare, isNull);
      expect(result.signalsMissing, contains('sleep_deep'));
      expect(result.signalsUsed, contains('sleep'));
    });

    test('a zero-length or reversed interval contributes nothing', () {
      final result = aggregateHealthSamples([
        HealthSample(signal: HealthSignal.sleepDeep, from: _day, to: _day),
        HealthSample(
          signal: HealthSignal.sleepRem,
          from: _day,
          to: _day.subtract(const Duration(hours: 1)),
        ),
      ], fallbackTimestamp: _day);
      expect(result.deepSleepMinutes, 0);
      expect(result.remSleepMinutes, 0);
      expect(result.signalsMissing, contains('sleep_deep'));
    });

    test('a signal present without a value is not counted as present', () {
      final result = aggregateHealthSamples([
        HealthSample(signal: HealthSignal.hrv, from: _day, to: _day),
      ], fallbackTimestamp: _day);
      expect(result.hrv, isNull);
      expect(result.signalsMissing, contains('hrv'));
    });

    test('the timestamp is the newest sample in the window', () {
      final newest = _day.add(const Duration(hours: 2));
      final result = aggregateHealthSamples([
        _point(HealthSignal.heartRate, 60, _day),
        _point(HealthSignal.heartRate, 61, newest),
      ], fallbackTimestamp: _day.subtract(const Duration(days: 1)));
      expect(result.timestamp, newest);
    });

    test('used and missing together name every signal exactly once', () {
      final result = aggregateHealthSamples([
        _point(HealthSignal.hrv, 55, _day),
      ], fallbackTimestamp: _day);
      final all = [...result.signalsUsed, ...result.signalsMissing];
      expect(all.toSet(), hasLength(HealthSignal.values.length));
      expect(all, hasLength(HealthSignal.values.length));
    });
  });

  group('derived recovery trends', () {
    test('no data yields no trend and says so', () {
      final result = computeRecoveryTrends(samples: const [], now: _day);
      expect(result.isEmpty, isTrue);
      expect(result.hrvTrendPercent, isNull);
      expect(result.restingHrDeviation, isNull);
      expect(result.signalsMissing, contains('hrv_trend'));
      expect(result.signalsMissing, contains('resting_hr_deviation'));
    });

    test('a single day gives a reading but no baseline to compare it with', () {
      final result = computeRecoveryTrends(
        samples: [_point(HealthSignal.hrv, 50, _day)],
        now: _day,
      );
      expect(result.hrvLatest, 50);
      expect(result.hrvBaseline, isNull);
      // Not zero: an unknown trend must not read as "no change".
      expect(result.hrvTrendPercent, isNull);
      expect(result.hrvDays, 1);
      expect(result.signalsMissing, contains('hrv_trend'));
    });

    test('a fall in HRV against baseline is reported as negative', () {
      final samples = <HealthSample>[
        for (var daysAgo = 1; daysAgo <= 4; daysAgo++)
          _point(HealthSignal.hrv, 50, _day.subtract(Duration(days: daysAgo))),
        _point(HealthSignal.hrv, 40, _day),
      ];
      final result = computeRecoveryTrends(samples: samples, now: _day);
      expect(result.hrvBaseline, 50);
      expect(result.hrvLatest, 40);
      expect(result.hrvTrendPercent, -20.0);
      expect(result.hrvDays, 5);
      expect(result.signalsMissing, isNot(contains('hrv_trend')));
    });

    test('an elevated resting heart rate is a positive deviation', () {
      final samples = <HealthSample>[
        for (var daysAgo = 1; daysAgo <= 3; daysAgo++)
          _point(HealthSignal.restingHeartRate, 58,
              _day.subtract(Duration(days: daysAgo))),
        _point(HealthSignal.restingHeartRate, 64, _day),
      ];
      final result = computeRecoveryTrends(samples: samples, now: _day);
      expect(result.restingHrBaseline, 58);
      expect(result.restingHrLatest, 64);
      expect(result.restingHrDeviation, 6.0);
    });

    test('many readings in one day count as one day, not many', () {
      // A device reporting hourly must not outweigh one reporting nightly.
      final samples = <HealthSample>[
        for (var hour = 0; hour < 10; hour++)
          _point(
              HealthSignal.hrv,
              20,
              _day
                  .subtract(const Duration(days: 1))
                  .add(Duration(hours: hour))),
        _point(HealthSignal.hrv, 60, _day.subtract(const Duration(days: 2))),
        _point(HealthSignal.hrv, 40, _day),
      ];
      final result = computeRecoveryTrends(samples: samples, now: _day);
      // Baseline is the mean of the two earlier *days*: (20 + 60) / 2.
      expect(result.hrvBaseline, 40);
      expect(result.hrvDays, 3);
    });

    test('samples older than the window are excluded from the baseline', () {
      final samples = <HealthSample>[
        _point(HealthSignal.hrv, 200, _day.subtract(const Duration(days: 30))),
        _point(HealthSignal.hrv, 50, _day.subtract(const Duration(days: 2))),
        _point(HealthSignal.hrv, 50, _day),
      ];
      final result = computeRecoveryTrends(samples: samples, now: _day);
      expect(result.hrvBaseline, 50);
      expect(result.hrvTrendPercent, 0.0);
      expect(result.hrvDays, 2);
    });

    test('one signal can trend while the other is absent', () {
      final samples = <HealthSample>[
        _point(HealthSignal.hrv, 50, _day.subtract(const Duration(days: 1))),
        _point(HealthSignal.hrv, 55, _day),
      ];
      final result = computeRecoveryTrends(samples: samples, now: _day);
      expect(result.hrvTrendPercent, 10.0);
      expect(result.restingHrDeviation, isNull);
      expect(result.signalsMissing, contains('resting_hr'));
      expect(result.signalsMissing, contains('resting_hr_deviation'));
      expect(result.signalsMissing, isNot(contains('hrv')));
    });

    test('the window never reports more days than it spans', () {
      final samples = <HealthSample>[
        for (var daysAgo = 0; daysAgo < 20; daysAgo++)
          _point(HealthSignal.hrv, 50, _day.subtract(Duration(days: daysAgo))),
      ];
      final result = computeRecoveryTrends(samples: samples, now: _day);
      expect(result.hrvDays, lessThanOrEqualTo(7));
    });
  });
}
