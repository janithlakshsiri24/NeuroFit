import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/screens/workout/widgets/exercise_timer.dart';

void main() {
  testWidgets('TC-06 timer counts down, pauses, completes once and resets',
      (tester) async {
    var completions = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ExerciseTimer(
          seconds: 3,
          autoStart: true,
          onComplete: () => completions++,
        ),
      ),
    ));

    expect(find.text('00:03'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:02'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:02'), findsOneWidget);
    expect(completions, 0);

    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:00'), findsOneWidget);
    expect(completions, 1);

    // A cancelled timer must not call onComplete a second time.
    await tester.pump(const Duration(seconds: 3));
    expect(completions, 1);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(find.text('00:03'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(completions, 1);
  });

  testWidgets('TC-06 timer pauses when the app leaves the foreground',
      (tester) async {
    var completions = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ExerciseTimer(
          seconds: 5,
          autoStart: true,
          onComplete: () => completions++,
        ),
      ),
    ));

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:04'), findsOneWidget);

    // Frames are disabled while the app is paused, so assert the pause after
    // resuming: the state should still read 00:04 and the icon should be play.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 3));
    expect(completions, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.text('00:04'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('00:00'), findsOneWidget);
    expect(completions, 1);
  });
}
