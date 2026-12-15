import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/utils/readiness_calculator.dart';

void main() {
  test('offline scores match Python backend across nullable boundary cases',
      () {
    final cases =
        jsonDecode(File('test/readiness_cases.json').readAsStringSync())
            as List;
    for (final item in cases) {
      final result = calculateLocalReadiness(
        hrv: (item['hrv'] as num?)?.toDouble(),
        sleepHours: (item['sleep'] as num?)?.toDouble(),
        restingHr: (item['restingHr'] as num?)?.toInt(),
        stress: (item['stress'] as num?)?.toInt(),
        date: DateTime(2026),
      );
      final reason = 'Inputs $item';
      expect(result.score, item['score'], reason: reason);
      expect(result.recoveryQuality, item['quality'], reason: reason);
      expect(result.recommendation, item['recommendation'], reason: reason);
      expect(result.category.toLowerCase(), item['category'], reason: reason);
      expect(result.signalsUsed, item['signalsUsed'], reason: reason);
      expect(result.signalsMissing, item['signalsMissing'], reason: reason);
    }
  });

  test('no scored signals produces no readiness score', () {
    final result = calculateLocalReadiness(
      hrv: null,
      restingHr: 58,
      sleepHours: null,
      stress: null,
      date: DateTime(2026),
    );
    expect(result.score, isNull);
    expect(result.recoveryQuality, isNull);
    expect(result.signalsUsed, isEmpty);
    expect(result.signalsMissing, ['hrv', 'sleep', 'stress']);
  });

  test('nullable signals and provenance survive local JSON persistence', () {
    final result = calculateLocalReadiness(
      hrv: 72,
      restingHr: null,
      sleepHours: 7.5,
      stress: null,
      date: DateTime(2026),
    );
    final restored = ReadinessScore.fromJson(result.toJson());
    expect(restored.hrv, 72);
    expect(restored.restingHr, isNull);
    expect(restored.sleepHours, 7.5);
    expect(restored.stressLevel, isNull);
    expect(restored.signalsUsed, ['hrv', 'sleep']);
    expect(restored.signalsMissing, ['stress', 'resting_hr']);
  });
}
