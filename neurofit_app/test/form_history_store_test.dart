import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/training/training_store.dart';

class _MemoryTrainingStore extends TrainingStore {
  @override
  bool get ready => true;
  @override
  String get uid => 'offline-user';
  final Map<String, Map<String, dynamic>> records = {};
  var _id = 0;

  @override
  String newId() => 'event-${_id++}';

  @override
  Future<void> edit(String kind, String id, Map<String, dynamic> fields) async {
    records[id] = {'id': id, 'kind': kind, ...?records[id], ...fields};
  }

  @override
  List<Map<String, dynamic>> rows(String kind) =>
      records.values.where((record) => record['kind'] == kind).toList();
}

void main() {
  test('form correction is saved offline and linked to the active workout',
      () async {
    final store = _MemoryTrainingStore()
      ..records['workout-1'] = {
        'id': 'workout-1',
        'kind': 'session',
        'date': '2026-12-13T10:00:00',
        'finished': false,
      };

    await store.recordFormEvent(
      exerciseName: 'Bodyweight Squats',
      issue: 'Knees caving inward',
      correction: 'Track your knees over your toes.',
      severity: 'warning',
      at: DateTime(2026, 12, 13, 10, 5),
    );

    final event = store.formHistory().single;
    expect(event['kind'], 'form_event');
    expect(event['sessionId'], 'workout-1');
    expect(event['exerciseName'], 'Bodyweight Squats');
    expect(event['issue'], 'Knees caving inward');
    expect(event['correction'], 'Track your knees over your toes.');
    expect(event['source'], 'on_device_pose');
  });

  test('form history can be filtered to one workout and ordered newest first',
      () async {
    final store = _MemoryTrainingStore();
    for (final (id, sessionId, hour) in [
      ('first', 'workout-1', 10),
      ('second', 'workout-2', 11),
      ('third', 'workout-1', 12),
    ]) {
      await store.edit('form_event', id, {
        'sessionId': sessionId,
        'recordedAt': DateTime(2026, 12, 13, hour).toIso8601String(),
      });
    }

    final events = store.formHistory(sessionId: 'workout-1');
    expect(events.map((event) => event['id']), ['third', 'first']);
  });

  test('standalone camera coaching is stored without a workout link', () async {
    final store = _MemoryTrainingStore();
    await store.recordFormEvent(
      exerciseName: 'Plank',
      issue: 'Hip sag',
      correction: 'Engage your core and glutes.',
      severity: 'warning',
      at: DateTime(2026, 12, 13, 13),
    );

    final event = store.formHistory().single;
    expect(event['issue'], 'Hip sag');
    expect(event.containsKey('sessionId'), isFalse);
  });
}
