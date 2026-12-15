import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:neurofit_app/app.dart';
import 'package:neurofit_app/main.dart' as neurofit;
import 'package:neurofit_app/providers/auth_provider.dart';
import 'package:neurofit_app/providers/health_provider.dart';
import 'package:neurofit_app/providers/vision_coach_provider.dart';
import 'package:neurofit_app/services/api_service.dart';
import 'package:neurofit_app/training/training_store.dart';

const _email = String.fromEnvironment('NEUROFIT_TEST_EMAIL');
const _password = String.fromEnvironment('NEUROFIT_TEST_PASSWORD');
const _secondEmail = String.fromEnvironment('NEUROFIT_TEST_EMAIL_2');
const _secondPassword = String.fromEnvironment('NEUROFIT_TEST_PASSWORD_2');
const _probeCamera = bool.fromEnvironment('NEUROFIT_SMOKE_CAMERA');
const _probeHealthConnect =
    bool.fromEnvironment('NEUROFIT_SMOKE_HEALTH_CONNECT');

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int attempts = 120,
}) async {
  for (var i = 0; i < attempts && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(finder, findsWidgets);
}

Future<void> _pumpUntilEnabled(
  WidgetTester tester,
  Finder finder,
) async {
  for (var i = 0; i < 120; i++) {
    if (finder.evaluate().isNotEmpty &&
        tester.widget<SwitchListTile>(finder).onChanged != null) {
      return;
    }
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(tester.widget<SwitchListTile>(finder).onChanged, isNotNull);
}

Future<void> _finishOnboardingIfNeeded(WidgetTester tester) async {
  for (var step = 0; step < 6; step++) {
    final next = find.text('Continue');
    if (next.evaluate().isEmpty) return;
    await tester.tap(next);
    await tester.pumpAndSettle();
  }
  final finish = find.text('Create my plan');
  if (finish.evaluate().isNotEmpty) {
    await tester.tap(finish);
    await tester.pumpAndSettle();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Firebase account can consent, calculate readiness, log and sync training',
    (tester) async {
      if (_email.isEmpty || _password.isEmpty) {
        fail(
            'Pass NEUROFIT_TEST_EMAIL and NEUROFIT_TEST_PASSWORD with --dart-define.');
      }

      await neurofit.main();
      await tester.pumpAndSettle();
      final rootContext = tester.element(find.byType(NeuroFitApp));
      final auth = Provider.of<AuthProvider>(rootContext, listen: false);
      if (auth.isAuthenticated) {
        await auth.signOut();
        await tester.pumpAndSettle();
      }

      final signIn = find.text('Sign in').first;
      await _pumpUntil(tester, signIn);
      await tester.tap(signIn);
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await _pumpUntil(tester, fields);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), _email);
      await tester.enterText(fields.at(1), _password);
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      final onboarding = find.text('Continue');
      final today = find.text('Today');
      for (var i = 0;
          i < 120 && today.evaluate().isEmpty && onboarding.evaluate().isEmpty;
          i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await _finishOnboardingIfNeeded(tester);
      await _pumpUntil(tester, today);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.isDemoMode, isFalse);

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy & data'));
      await tester.pump();
      final consentTile =
          find.widgetWithText(SwitchListTile, 'Allow health-data processing');
      await _pumpUntilEnabled(tester, consentTile);
      if (!tester.widget<SwitchListTile>(consentTile).value) {
        await tester.tap(consentTile);
        await _pumpUntil(tester, find.textContaining('Consent is on'));
      }

      final user = FirebaseAuth.instance.currentUser!;
      final api = ApiService()..setAuthToken((await user.getIdToken())!);
      final readiness = await api.calculateReadiness(
        hrv: 52,
        restingHr: 59,
        sleepHours: 7.5,
        stress: null,
      );
      expect(readiness.score, isNotNull);
      await api.saveReadinessScore(user.uid, readiness);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Workout').last);
      await _pumpUntil(tester, find.text('CHOOSE A ROUTINE'));
      final store = Provider.of<TrainingStore>(rootContext, listen: false);
      for (var i = 0; i < 120 && !store.ready; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(store.ready, isTrue);
      if (store.rows('routine').isEmpty) {
        await tester.tap(find.text('Create starter routine'));
        await tester.pumpAndSettle();
      }
      var usableRoutines = store
          .rows('routine')
          .where((routine) => store.items(routine).isNotEmpty)
          .toList();
      if (usableRoutines.isEmpty) {
        await store.starter('Push/Pull/Legs');
        await tester.pumpAndSettle();
        usableRoutines = store
            .rows('routine')
            .where((routine) => store.items(routine).isNotEmpty)
            .toList();
      }
      expect(usableRoutines, isNotEmpty);
      final routineName = usableRoutines.first['name'] as String;
      final routine = find.text(routineName).first;
      await _pumpUntil(tester, routine);
      await tester.tap(routine);
      await _pumpUntil(tester, find.text('Add set'));
      await tester.tap(find.text('Add set').first);
      await tester.pumpAndSettle();
      final setFields = find.byType(TextField);
      expect(setFields, findsNWidgets(2));
      await tester.enterText(setFields.at(0), '20');
      await tester.enterText(setFields.at(1), '8');
      await tester.ensureVisible(find.text('Save set'));
      await tester.tap(find.text('Save set'));
      await tester.pump(const Duration(seconds: 1));
      await _pumpUntil(tester, find.text('Finish workout'));
      await tester.tap(find.text('Finish workout'));
      await tester.pump(const Duration(milliseconds: 500));

      await store.recordFormEvent(
        exerciseName: 'Bodyweight Squat',
        issue: 'Smoke-test cue',
        correction: 'Keep knees aligned with toes',
        severity: 'warning',
      );
      for (var i = 0; i < 120 && store.syncing; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await store.sync();
      expect(
          store
              .formHistory()
              .any((event) => event['issue'] == 'Smoke-test cue'),
          isTrue);
      expect(
        store.pending,
        0,
        reason: 'The server should acknowledge sync operations.',
      );

      if (_probeCamera) {
        final vision =
            Provider.of<VisionCoachProvider>(rootContext, listen: false);
        await vision.initializeCamera();
        expect(vision.isCameraReady || vision.cameraError != null, isTrue);
      }
      if (_probeHealthConnect) {
        final health = Provider.of<HealthProvider>(rootContext, listen: false);
        await health.initialize(userId: user.uid);
        expect(health.isLoading, isFalse);
      }

      if (_secondEmail.isNotEmpty || _secondPassword.isNotEmpty) {
        if (_secondEmail.isEmpty || _secondPassword.isEmpty) {
          fail(
              'Provide both NEUROFIT_TEST_EMAIL_2 and NEUROFIT_TEST_PASSWORD_2.');
        }
        await FirebaseAuth.instance.signOut();
        final second = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _secondEmail,
          password: _secondPassword,
        );
        await store.initialize(second.user!.uid);
        await store.sync();
        expect(
          store
              .formHistory()
              .any((event) => event['issue'] == 'Smoke-test cue'),
          isFalse,
          reason:
              'The second account must not see the first account’s form data.',
        );
      }

      final offlineUid =
          'offline_demo_smoke_${DateTime.now().microsecondsSinceEpoch}';
      await store.initialize(offlineUid);
      await store.edit('session', 'offline-smoke-session', {
        'name': 'Offline smoke check',
        'finished': false,
      });
      await store.sync();
      expect(store.pending, 1,
          reason:
              'Offline edits should remain local until a matching account syncs.');
      final otherOfflineUid = '${offlineUid}_other';
      await store.initialize(otherOfflineUid);
      expect(store.entity('offline-smoke-session'), isNull);
      await store.initialize(offlineUid);
      expect(store.entity('offline-smoke-session'), isNotNull,
          reason:
              'An offline edit should survive reloading its account store.');
      await store.deleteLocalFor(offlineUid);
      await store.deleteLocalFor(otherOfflineUid);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
