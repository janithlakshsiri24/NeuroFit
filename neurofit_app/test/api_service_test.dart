import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neurofit_app/services/api_service.dart';

void main() {
  test('readiness request sends measured values with bearer token', () async {
    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/readiness/calculate'));
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {
        'hrv_ms': 52.0,
        'resting_hr': null,
        'sleep_hours': 7.5,
        'stress_level': null,
        'active_calories': null,
      });
      return http.Response(
          jsonEncode({
            'date': '2026-12-16T00:00:00',
            'score': 80,
            'recommendation': 'Moderate training',
            'signals_used': ['hrv', 'sleep'],
            'signals_missing': ['stress', 'resting_hr', 'active_calories'],
          }),
          200);
    });
    await http.runWithClient(() async {
      final api = ApiService()..setAuthToken('test-token');
      final score = await api.calculateReadiness(
          hrv: 52, restingHr: null, sleepHours: 7.5, stress: null);
      expect(score.score, 80);
      expect(score.signalsMissing, ['stress', 'resting_hr', 'active_calories']);
    }, () => client);
  });

  test('readiness API failure is surfaced', () async {
    final client = MockClient((_) async => http.Response('Unauthorized', 401));
    await http.runWithClient(() async {
      final api = ApiService()..setAuthToken('expired');
      await expectLater(
          api.calculateReadiness(
              hrv: null, restingHr: null, sleepHours: null, stress: null),
          throwsA(isA<Exception>()));
    }, () => client);
  });
}
