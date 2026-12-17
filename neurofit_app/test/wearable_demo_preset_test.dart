import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/providers/health_provider.dart';

void main() {
  test('wearable demo presets use the shared readiness pipeline', () {
    final provider = HealthProvider();
    provider.selectDemoPreset(WearableDemoPreset.fitbitProfile);
    final fitbitScore = provider.readinessScore!.score;
    expect(
        provider.readinessSourceLabel, 'Simulated Demo Data · Fitbit Profile');
    expect(provider.readinessScore!.activeCalories, 320);

    provider.selectDemoPreset(WearableDemoPreset.wearOsHighStrain);
    expect(provider.readinessScore!.activeCalories, 1180);
    expect(provider.readinessScore!.score, lessThan(fitbitScore!));
    expect(provider.readinessSourceLabel,
        'Simulated Demo Data · Wear OS High Strain');

    provider.selectDemoPreset(null);
    expect(provider.readinessScore, isNull);
    expect(provider.readinessSourceLabel, isNull);
  });
}
