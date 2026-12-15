import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/screens/workout/workout_screen.dart';
import 'package:neurofit_app/services/workout_catalog_service.dart';
import 'package:neurofit_app/theme/neurofit_theme.dart';

void main() {
  testWidgets('catalog switches between weekly and category plans on phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(
              create: (_) => AuthProvider(firebaseAvailable: false)),
          ChangeNotifierProvider(create: (_) => WorkoutProvider()),
        ],
        child: MaterialApp(
            theme: NeuroFitDesignTheme.dark, home: const WorkoutScreen())));
    expect(find.text('Workout catalog'), findsOneWidget);
    await tester.tap(find.text('All plans'));
    await tester.pumpAndSettle();
    expect(find.text('TRAINING CATEGORIES'), findsOneWidget);
    final firstCategory = WorkoutCatalogService.categories.first.title;
    await tester.tap(find.text(firstCategory).first);
    await tester.pumpAndSettle();
    expect(find.text('All categories'), findsOneWidget);
    expect(find.text('Start workout'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
