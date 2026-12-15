import 'package:health/health.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/biometric_data.dart';
import '../utils/readiness_calculator.dart';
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

  Future<bool> requestPermissions() async {
    if (!await isAvailable()) return false;
    final types = <HealthDataType>[
      HealthDataType.HEART_RATE,
      HealthDataType.RESTING_HEART_RATE,
      HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
      HealthDataType.SLEEP_ASLEEP,
    ];
    final permissions = types.map((_) => HealthDataAccess.READ).toList();
    _authorized =
        await _health.requestAuthorization(types, permissions: permissions);
    return _authorized;
  }

  Future<List<BiometricData>> fetchBiometricData({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!_authorized && !await requestPermissions()) return const [];
    final points = await _health.getHealthDataFromTypes(
      types: [
        HealthDataType.HEART_RATE,
        HealthDataType.RESTING_HEART_RATE,
        HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
        HealthDataType.SLEEP_ASLEEP,
      ],
      startTime: startDate,
      endTime: endDate,
    );
    final cleaned = _health.removeDuplicates(points);
    double? hrv;
    double? heartRate;
    var heartRateCount = 0;
    double? restingHeartRate;
    var restingHeartRateCount = 0;
    int sleepMinutes = 0;
    DateTime latest = endDate;
    for (final point in cleaned) {
      final value = point.value;
      final number =
          value is NumericHealthValue ? value.numericValue.toDouble() : null;
      if (point.type == HealthDataType.HEART_RATE_VARIABILITY_RMSSD &&
          number != null) hrv = number;
      if (point.type == HealthDataType.HEART_RATE && number != null) {
        heartRate = (heartRate ?? 0) + number;
        heartRateCount++;
      }
      if (point.type == HealthDataType.RESTING_HEART_RATE && number != null) {
        restingHeartRate = (restingHeartRate ?? 0) + number;
        restingHeartRateCount++;
      }
      if (point.type == HealthDataType.SLEEP_ASLEEP &&
          point.dateTo.isAfter(point.dateFrom)) {
        sleepMinutes += point.dateTo.difference(point.dateFrom).inMinutes;
      }
      if (point.dateTo.isAfter(latest) || latest == endDate)
        latest = point.dateTo;
    }
    if (heartRateCount > 0) heartRate = heartRate! / heartRateCount;
    if (restingHeartRateCount > 0) {
      restingHeartRate = restingHeartRate! / restingHeartRateCount;
    }
    if (hrv == null &&
        heartRate == null &&
        restingHeartRate == null &&
        sleepMinutes == 0) {
      return const [];
    }
    return [
      BiometricData(
        timestamp: latest,
        hrv: hrv,
        heartRate: heartRate,
        restingHeartRate: restingHeartRate,
        sleepMinutes: sleepMinutes,
        stressScore: null,
      ),
    ];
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
