import 'package:health/health.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/biometric_data.dart';
import '../utils/readiness_calculator.dart';
import 'health_aggregation.dart';
import 'api_service.dart';
import '../models/readiness_score.dart';

class HealthConnectService {
  final Health _health = Health();
  final ApiService _api = ApiService();
  bool _authorized = false;

  Future<bool> isAvailable() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _health.isHealthConnectAvailable();
    } catch (_) {
      return false;
    }
  }

  /// The platform types the app reads, and the neutral signal each maps to.
  ///
  /// The proposal asks for sleep *stage* distribution, respiratory rate and
  /// active energy alongside HRV and resting heart rate, so all of them are
  /// requested together; Health Connect grants them individually and the
  /// aggregation reports whichever the user withheld.
  static const Map<HealthDataType, HealthSignal> readTypes = {
    HealthDataType.HEART_RATE: HealthSignal.heartRate,
    HealthDataType.RESTING_HEART_RATE: HealthSignal.restingHeartRate,
    HealthDataType.HEART_RATE_VARIABILITY_RMSSD: HealthSignal.hrv,
    HealthDataType.SLEEP_ASLEEP: HealthSignal.sleepAsleep,
    HealthDataType.SLEEP_DEEP: HealthSignal.sleepDeep,
    HealthDataType.SLEEP_REM: HealthSignal.sleepRem,
    HealthDataType.SLEEP_LIGHT: HealthSignal.sleepLight,
    HealthDataType.SLEEP_AWAKE: HealthSignal.sleepAwake,
    HealthDataType.RESPIRATORY_RATE: HealthSignal.respiratoryRate,
    HealthDataType.ACTIVE_ENERGY_BURNED: HealthSignal.activeEnergy,
  };

  Future<bool> requestPermissions() async {
    if (!await isAvailable()) return false;
    final types = readTypes.keys.toList();
    final permissions = types.map((_) => HealthDataAccess.READ).toList();
    _authorized =
        await _health.requestAuthorization(types, permissions: permissions);
    return _authorized;
  }

  /// Translate platform points into the neutral samples the aggregation takes.
  static List<HealthSample> samplesFrom(Iterable<HealthDataPoint> points) {
    final samples = <HealthSample>[];
    for (final point in points) {
      final signal = readTypes[point.type];
      if (signal == null) continue;
      final value = point.value;
      samples.add(HealthSample(
        signal: signal,
        value:
            value is NumericHealthValue ? value.numericValue.toDouble() : null,
        from: point.dateFrom,
        to: point.dateTo,
      ));
    }
    return samples;
  }

  Future<List<BiometricData>> fetchBiometricData({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final aggregate = await fetchAggregate(
      startDate: startDate,
      endDate: endDate,
    );
    if (aggregate == null || aggregate.isEmpty) return const [];
    return [
      BiometricData(
        timestamp: aggregate.timestamp,
        hrv: aggregate.hrv,
        heartRate: aggregate.heartRate,
        restingHeartRate: aggregate.restingHeartRate,
        sleepMinutes: aggregate.sleepMinutes,
        respiratoryRate: aggregate.respiratoryRate?.round(),
        caloriesBurned: aggregate.activeEnergyKcal,
        stressScore: null,
      ),
    ];
  }

  Future<List<BiometricData>> fetchDailyHrvSeries({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!_authorized && !await requestPermissions()) return const [];
    final points = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.HEART_RATE_VARIABILITY_RMSSD],
      startTime: startDate,
      endTime: endDate,
    );
    final samples = samplesFrom(_health.removeDuplicates(points))
        .where((sample) => sample.value != null)
        .toList()
      ..sort((a, b) => a.to.compareTo(b.to));
    final latestByDay = <String, HealthSample>{};
    for (final sample in samples) {
      final day = '${sample.to.year}-${sample.to.month}-${sample.to.day}';
      latestByDay[day] = sample;
    }
    return latestByDay.values
        .map((sample) => BiometricData(
              timestamp: sample.to,
              hrv: sample.value,
            ))
        .toList();
  }

  /// Read a window and reduce it, keeping the stage and trend detail that
  /// [BiometricData] has no fields for.
  Future<BiometricAggregate?> fetchAggregate({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!_authorized && !await requestPermissions()) return null;
    final points = await _health.getHealthDataFromTypes(
      types: readTypes.keys.toList(),
      startTime: startDate,
      endTime: endDate,
    );
    return aggregateHealthSamples(
      samplesFrom(_health.removeDuplicates(points)),
      fallbackTimestamp: endDate,
    );
  }

  /// Seven-day HRV trend and resting-heart-rate deviation from baseline.
  Future<RecoveryTrends?> fetchRecoveryTrends({
    DateTime? now,
    int windowDays = 7,
  }) async {
    if (!_authorized && !await requestPermissions()) return null;
    final end = now ?? DateTime.now();
    final points = await _health.getHealthDataFromTypes(
      types: const [
        HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
        HealthDataType.RESTING_HEART_RATE,
      ],
      startTime: end.subtract(Duration(days: windowDays)),
      endTime: end,
    );
    return computeRecoveryTrends(
      samples: samplesFrom(_health.removeDuplicates(points)),
      now: end,
      windowDays: windowDays,
    );
  }

  Future<ReadinessScore?> calculateReadinessScore() async {
    final now = DateTime.now();
    final points = await fetchBiometricData(
      startDate: now.subtract(const Duration(hours: 24)),
      endDate: now,
    );
    if (points.isEmpty) {
      return calculateLocalReadiness(
        hrv: null,
        restingHr: null,
        sleepHours: null,
        stress: null,
        date: now,
      );
    }
    final point = points.last;
    final sleepHours = point.sleepMinutes != null && point.sleepMinutes! > 0
        ? point.sleepMinutes! / 60.0
        : null;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('Offline calculation only');
      final token = await user.getIdToken();
      if (token == null) throw StateError('No Firebase token available');
      _api.setAuthToken(token);
      return await _api.calculateReadiness(
        hrv: point.hrv,
        restingHr: point.restingHeartRate?.round(),
        sleepHours: sleepHours,
        stress: point.stressScore,
      );
    } catch (_) {
      return calculateLocalReadiness(
        hrv: point.hrv,
        restingHr: point.restingHeartRate?.round(),
        sleepHours: sleepHours,
        stress: point.stressScore,
        date: point.timestamp,
      );
    }
  }
}
