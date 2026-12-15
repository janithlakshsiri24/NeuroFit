import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/training/training_store.dart';

void main() {
  test('sync retry backoff is bounded and increases between attempts', () {
    final delays = List.generate(
      7,
      (index) => TrainingStore.syncRetryDelay(index + 1).inSeconds,
    );

    expect(delays, [5, 10, 20, 40, 80, 160, 300]);
    expect(TrainingStore.syncRetryDelay(100), const Duration(seconds: 300));
  });
}
