import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/training/training_notifications.dart';

void main() {
  test('two routines on the same weekday get separate reminder IDs', () {
    final notifications = TrainingNotifications.instance;
    expect(notifications.reminderId('routine-a'),
        isNot(notifications.reminderId('routine-b')));
    expect(notifications.reminderId('routine-a'),
        notifications.reminderId('routine-a'));
  });
}
