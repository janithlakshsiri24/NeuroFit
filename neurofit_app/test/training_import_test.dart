import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/training/training_import.dart';

void main() {
  test('Apple Health XML imports body weight and skips malformed records', () {
    final preview = parseTrainingImport('''
<HealthData>
  <Record type="HKQuantityTypeIdentifierBodyMass" value="150" unit="lb" startDate="2026-12-10T08:00:00" />
  <Record type="HKQuantityTypeIdentifierBodyMass" value="bad" unit="kg" startDate="2026-12-11T08:00:00" />
</HealthData>
''', 'Apple Health XML');
    expect(preview.records, hasLength(1));
    expect(preview.records.single['kind'], 'weight');
    expect(preview.records.single['kg'] as double, closeTo(68.04, 0.01));
    expect(preview.warnings, hasLength(1));
  });

  test('CSV import normalizes pounds and rejects invalid rows', () {
    final preview = parseTrainingImport(
        'Date,Exercise,Weight (lbs),Reps,Title\n'
        '2026-12-10,Barbell Squat,100,8,Strength\n'
        '2026-12-10,Barbell Squat,-20,8,Strength\n',
        'Strong');
    final session = preview.records.singleWhere((r) => r['kind'] == 'session');
    expect((session['set:row1'] as Map)['weight'] as double,
        closeTo(45.36, 0.01));
    expect(preview.warnings, hasLength(1));
  });
}
