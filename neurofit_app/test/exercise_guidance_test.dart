import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/screens/workout/exercise_guidance_viewer.dart';
import 'package:neurofit_app/services/exercise_guidance_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Exercise image resolution', () {
    test('bundled catalog image map is valid and contains matched exercises',
        () async {
      final folders = await ExerciseImageResolver.loadCatalogImageFolders();
      expect(folders.length, greaterThan(100));
      expect(folders['0001'], '3_4_Sit-Up');
    });

    test('uses verified catalog folder matches for start and peak images', () {
      final record = <String, dynamic>{'id': '0001', 'name': '3/4 sit-up'};
      final folder = ExerciseImageResolver.folderForRecord(
        record,
        catalogFolders: const {'0001': '3_4_Sit-Up'},
      );

      expect(folder, '3_4_Sit-Up');
      expect(
        ExerciseImageResolver.imageUrl(folder, 0),
        'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main/exercises/3_4_Sit-Up/0.jpg',
      );
      expect(
        ExerciseImageResolver.imageUrl(folder, 1),
        'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main/exercises/3_4_Sit-Up/1.jpg',
      );
    });

    test('normalizes exercise names and forms targeted external YouTube URL',
        () {
      expect(ExerciseGuidanceService.normalizeName('  Push-Up! '), 'push up');
      final uri = ExerciseGuidanceService.youtubeSearchUri('Deadlift');
      expect(uri.host, 'www.youtube.com');
      expect(uri.path, '/results');
      expect(
          uri.queryParameters['search_query'], 'Deadlift proper form tutorial');
    });

    testWidgets('shows a local fallback when the image is offline or missing',
        (tester) async {
      const guidance = ExerciseGuidance(
        id: 'offline',
        name: 'Offline Exercise',
        steps: ['Keep your back neutral.'],
        primaryMuscle: 'Back',
        secondaryMuscles: [],
        equipment: 'Dumbbell',
        imageFolder: 'folder_that_does_not_exist',
      );
      await tester.pumpWidget(const MaterialApp(
        home: ExerciseGuidanceViewer(guidance: guidance),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Illustration unavailable · follow the steps below'),
          findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Keep your back neutral.'),
        200,
      );
      expect(find.text('Keep your back neutral.'), findsOneWidget);
    });
  });

  testWidgets('renders exercise steps and muscle chips', (tester) async {
    const guidance = ExerciseGuidance(
      id: 'curl',
      name: 'Dumbbell Pullover',
      steps: ['Stand tall.', 'Curl without swinging.'],
      primaryMuscle: 'Chest',
      secondaryMuscles: ['Forearms'],
      equipment: 'Dumbbell',
      imageFolder: null,
    );
    await tester.pumpWidget(const MaterialApp(
      home: ExerciseGuidanceViewer(guidance: guidance),
    ));

    await tester.scrollUntilVisible(find.text('How to perform it'), 200);
    expect(find.text('How to perform it'), findsOneWidget);
    expect(find.text('Stand tall.'), findsOneWidget);
    expect(find.text('Curl without swinging.'), findsOneWidget);
    expect(find.text('Primary · Chest'), findsOneWidget);
    expect(find.text('Forearms'), findsOneWidget);
    expect(find.text('Guidance Mode'), findsOneWidget);
  });

  testWidgets('start and peak rep toggle updates the image guidance label',
      (tester) async {
    const guidance = ExerciseGuidance(
      id: 'squat',
      name: 'Squat',
      steps: ['Brace your trunk.'],
      primaryMuscle: 'Quadriceps',
      secondaryMuscles: [],
      equipment: 'Bodyweight',
      imageFolder: null,
    );
    await tester.pumpWidget(const MaterialApp(
      home: ExerciseGuidanceViewer(guidance: guidance),
    ));

    expect(find.text('Start position'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peak rep'));
    await tester.pumpAndSettle();
    expect(find.text('Peak position'), findsOneWidget);
  });

  testWidgets('YouTube action launches a targeted URL externally',
      (tester) async {
    Uri? launched;
    const guidance = ExerciseGuidance(
      id: 'deadlift',
      name: 'Deadlift',
      steps: ['Hinge at the hips.'],
      primaryMuscle: 'Hamstrings',
      secondaryMuscles: [],
      equipment: 'Barbell',
      imageFolder: null,
    );
    await tester.pumpWidget(MaterialApp(
      home: ExerciseGuidanceViewer(
        guidance: guidance,
        externalLauncher: (uri) async {
          launched = uri;
          return true;
        },
      ),
    ));

    await tester.scrollUntilVisible(
      find.text('Watch tutorial in YouTube app'),
      250,
    );
    await tester.tap(find.text('Watch tutorial in YouTube app'));
    await tester.pumpAndSettle();

    expect(launched?.host, 'www.youtube.com');
    expect(launched?.queryParameters['search_query'],
        'Deadlift proper form tutorial');
  });
}
