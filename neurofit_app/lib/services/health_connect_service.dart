import 'package:health/health.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/biometric_data.dart';
import '../utils/readiness_calculator.dart';
import 'health_aggregation.dart';
import 'api_service.dart';
import '../models/readiness_score.dart';

class HealthConnectService {
  HealthConnectService({Health? health}) : _health = health ?? Health();

  final Health _health;
  final ApiService _api = ApiService();
  Set<HealthDataType> _grantedTypes = {};
  Set<String> _lastSourceBrands = {};

  List<String> get sourceBrands => _lastSourceBrands.toList()..sort();

  /// Health Connect attributes records to the app that wrote them. This is
  /// source-app attribution; it does not prove which physical wearable made
  /// the measurement.
  static String mapSourceBrand(String sourceId, String sourceName) {
    final source = '$sourceId $sourceName'.toLowerCase();
    if (source.contains('fitbit')) return 'Fitbit';
    if (source.contains('garmin')) return 'Garmin';
    if (source.contains('samsung') || source.contains('shealth')) {
      return 'Samsung Health';
    }
    if (source.contains('wear os') || source.contains('wearos')) {
      return 'Wear OS';
    }
    if (source.contains('google.android.apps.fitness') ||
        source.contains('google fit')) {
      return 'Google Fit';
    }
    return 'Health Connect';
  }

  int get grantedPermissionCount => _grantedTypes.length;
  int get requestedPermissionCount => readTypes.length;
  bool get hasAnyPermission => _grantedTypes.isNotEmpty;
  bool get hasAllPermissions => _grantedTypes.length == readTypes.length;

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

  /// Re-check each grant separately. Health Connect permissions are granular
  /// and may be revoked while the app is running.
  Future<bool> refreshPermissions() async {
    if (!await isAvailable()) {
      _grantedTypes = {};
      return false;
    }
    final types = readTypes.keys.toList();
    final permissions = types.map((_) => HealthDataAccess.READ).toList();
    final granted = <HealthDataType>{};
    for (var i = 0; i < types.length; i++) {
      try {
        if (await _health.hasPermissions(
              [types[i]],
              permissions: [permissions[i]],
            ) ==
            true) {
          granted.add(types[i]);
        }
      } catch (_) {
        // A concurrent revoke or Health Connect error is treated as no grant.
      }
    }
    _grantedTypes = granted;
    return hasAnyPermission;
  }

  /// Request only missing data types, then re-read the actual grants.
  /// A partial grant remains useful; reads are limited to granted types.
  Future<bool> requestPermissions() async {
    if (!await isAvailable()) {
      _grantedTypes = {};
      return false;
    }
    await refreshPermissions();
    final missing =
        readTypes.keys.where((type) => !_grantedTypes.contains(type)).toList();
    if (missing.isEmpty) return true;
    try {
      await _health.requestAuthorization(
        missing,
        permissions: List.filled(missing.length, HealthDataAccess.READ),
      );
    } catch (_) {
      // Read back grants even if the request reports a partial/denied result.
    }
    return refreshPermissions();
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
    if (!await refreshPermissions() ||
        !_grantedTypes.contains(HealthDataType.HEART_RATE_VARIABILITY_RMSSD)) {
      return const [];
    }
    final points = await _readPoints(
      types: const [HealthDataType.HEART_RATE_VARIABILITY_RMSSD],
      startDate: startDate,
      endDate: endDate,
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
    if (!await refreshPermissions()) {
      _lastSourceBrands = {};
      return null;
    }
    final points = await _readPoints(
      types: _grantedTypes.toList(),
      startDate: startDate,
      endDate: endDate,
    );
    _lastSourceBrands = {};
    _lastSourceBrands = points
        .map((point) => mapSourceBrand(point.sourceId, point.sourceName))
        .toSet();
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
    if (!await refreshPermissions()) return null;
    final trendTypes = <HealthDataType>{
      if (_grantedTypes.contains(HealthDataType.HEART_RATE_VARIABILITY_RMSSD))
        HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
      if (_grantedTypes.contains(HealthDataType.RESTING_HEART_RATE))
        HealthDataType.RESTING_HEART_RATE,
    };
    if (trendTypes.isEmpty) return null;
    final end = now ?? DateTime.now();
    final points = await _readPoints(
      types: trendTypes.toList(),
      startDate: end.subtract(Duration(days: windowDays)),
      endDate: end,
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
        activeCalories: point.caloriesBurned,
      );
    } catch (_) {
      return calculateLocalReadiness(
        hrv: point.hrv,
        restingHr: point.restingHeartRate?.round(),
        sleepHours: sleepHours,
        stress: point.stressScore,
        activeCalories: point.caloriesBurned,
        date: point.timestamp,
      );
    }
  }

  Future<List<HealthDataPoint>> _readPoints({
    required List<HealthDataType> types,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (types.isEmpty) return const [];
    try {
      return await _health.getHealthDataFromTypes(
        types: types,
        startTime: startDate,
        endTime: endDate,
      );
    } catch (_) {
      // Permissions can be revoked between the pre-read check and the query.
      await refreshPermissions();
      return const [];
    }
  }
}
