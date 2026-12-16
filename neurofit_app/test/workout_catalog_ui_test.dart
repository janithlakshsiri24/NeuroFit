import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/screens/workout/workout_screen.dart';
import 'package:neurofit_app/services/workout_catalog_service.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('catalog filters real plan categories on a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _ReadyTrainingStore();

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => AuthProvider(firebaseAvailable: false)),
        ChangeNotifierProvider<TrainingStore>.value(value: store),
        ChangeNotifierProvider(
            create: (_) => WorkoutProvider(trainingStore: store)),
      ],
      child: const MaterialApp(home: WorkoutScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Your training'), findsOneWidget);
    expect(find.byType(UiFloatingTabBar), findsOneWidget);
    expect(
        find.text(WorkoutCatalogService.categories.first.title), findsWidgets);

    await tester.ensureVisible(
        find.text(WorkoutCatalogService.categories.first.title).first);
    await tester
        .tap(find.text(WorkoutCatalogService.categories.first.title).first);
    await tester.pumpAndSettle();
    expect(find.text(WorkoutCatalogService.categories.first.plans.first.name),
        findsOneWidget);
    expect(find.text('Start workout'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

class _ReadyTrainingStore extends TrainingStore {
  @override
  Future<void> initialize(String userId) async {
    uid = userId;
    ready = true;
    notifyListeners();
  }

  @override
  List<Record> rows(String kind) => const [];

  @override
  List<Record> items(Record routine) => const [];

  @override
  List<Record> sets(Record session) => const [];
}
