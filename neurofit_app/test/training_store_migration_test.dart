// HIST-1..5: the legacy stores migrate into TrainingStore exactly once, and
// readiness lives in the canonical store alongside sessions.
//
// These run against the real SQLite engine through sqflite_common_ffi rather
// than a fake, because what is being tested is persistence: that the migration
// marker survives, that adopted rows keep their identity, and that a restart
// sees the same entities.
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/models/workout_session.dart';
import 'package:neurofit_app/training/training_store.dart';
import 'package:neurofit_app/training/workout_session_adapter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

WorkoutSession legacySession({
  String id = 'legacy-1',
  String planId = 'hiit_strength_02',
  String status = 'completed',
  DateTime? start,
}) =>
    WorkoutSession(
      id: id,
      workoutPlanId: planId,
      userId: 'alice',
      startTime: start ?? DateTime(2026, 12, 1, 7, 30),
      endTime: status == 'completed' ? DateTime(2026, 12, 1, 8, 10) : null,
      status: status,
      caloriesBurned: 310,
      averageHeartRate: 142,
      formCorrections: 2,
      completedExercises: const [],
    );

ReadinessScore readiness(DateTime date, int score) => ReadinessScore(
      date: date,
      score: score,
      hrv: 62,
      restingHr: 54,
      sleepHours: 7.5,
      stressLevel: 20,
      recoveryQuality: 0.8,
      recommendation: 'Moderate training',
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // The real catalog is a 16 MB asset irrelevant to these tests.
    TrainingStore.catalogForTesting = const [];
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await databaseFactory
        .deleteDatabase('${await databaseFactory.getDatabasesPath()}/neurofit_training.db');
  });

  Future<TrainingStore> openStore(String uid) async {
    final store = TrainingStore();
    await store.initialize(uid);
    return store;
  }

  group('account identity', () {
    test('a missing or empty id becomes the one offline account', () {
      expect(TrainingStore.accountIdFor(null), TrainingStore.offlineAccountId);
      expect(TrainingStore.accountIdFor(''), TrainingStore.offlineAccountId);
      expect(TrainingStore.accountIdFor('alice'), 'alice');
    });

    test('every offline spelling is recognised as unsyncable', () {
      for (final id in [
        '',
        TrainingStore.offlineAccountId,
        'offline_demo_user',
        'offline_demo_a_b_com',
      ]) {
        expect(TrainingStore.isOfflineAccountId(id), isTrue, reason: id);
      }
      expect(TrainingStore.isOfflineAccountId('alice'), isFalse);
    });

    test('a demo account does not attempt to sync', () async {
      final store = await openStore('offline_demo_user');
      await store.edit('session', 's1', {'name': 'Session'});
      expect(store.pending, 1);
      // Would throw on a network call if it were attempted; autoSync must
      // return before reaching one.
      await store.autoSync();
      expect(store.syncMessage, isNull);
      expect(store.pending, 1);
    });
  });

  group('legacy offline rows', () {
    test('rows written under the old identifier are adopted once', () async {
      final old = TrainingStore();
      await old.initialize('local-user');
      await old.edit('session', 'carried-over', {'name': 'Older session'});
      expect(old.rows('session').single['name'], 'Older session');

      final store = await openStore(TrainingStore.offlineAccountId);
      expect(store.rows('session').single['id'], 'carried-over');
      expect(store.rows('session').single['name'], 'Older session');

      // A second open finds nothing left to adopt and keeps the same data.
      final reopened = await openStore(TrainingStore.offlineAccountId);
      expect(reopened.rows('session'), hasLength(1));
    });

    test('a signed-in account is never given the offline rows', () async {
      final old = TrainingStore();
      await old.initialize('local-user');
      await old.edit('session', 'carried-over', {'name': 'Older session'});

      final alice = await openStore('alice');
      expect(alice.rows('session'), isEmpty);
    });
  });

  group('one-time migration', () {
    test('imports workouts and readiness, then does not run again', () async {
      final store = await openStore('alice');
      var workoutCalls = 0;
      var readinessCalls = 0;

      Future<bool> migrate() => store.migrateLegacyHistory(
            workouts: () async {
              workoutCalls++;
              return [legacySession()];
            },
            readiness: () async {
              readinessCalls++;
              return [readiness(DateTime(2026, 12, 1, 6), 71)];
            },
          );

      expect(await migrate(), isTrue);
      expect(store.rows('session'), hasLength(1));
      expect(store.readinessHistory(), hasLength(1));
      expect(await store.hasMigrated('alice'), isTrue);

      // The second call must not touch the legacy stores at all: it used to
      // re-page the whole remote history on every Progress screen load.
      expect(await migrate(), isFalse);
      expect(workoutCalls, 1);
      expect(readinessCalls, 1);
      expect(store.rows('session'), hasLength(1));
    });

    test('a failure leaves the marker unset so it is retried', () async {
      final store = await openStore('alice');
      final failed = await store.migrateLegacyHistory(
        workouts: () async => throw StateError('network down'),
        readiness: () async => const [],
      );
      expect(failed, isFalse);
      expect(await store.hasMigrated('alice'), isFalse);

      final retried = await store.migrateLegacyHistory(
        workouts: () async => [legacySession()],
        readiness: () async => const [],
      );
      expect(retried, isTrue);
      expect(store.rows('session'), hasLength(1));
    });

    test('a partial import is not duplicated when it is retried', () async {
      final store = await openStore('alice');
      await store.migrateLegacyHistory(
        workouts: () async => [legacySession()],
        readiness: () async => throw StateError('readiness unavailable'),
      );
      expect(store.rows('session'), hasLength(1));

      await store.migrateLegacyHistory(
        workouts: () async => [legacySession()],
        readiness: () async => [readiness(DateTime(2026, 12, 1, 6), 71)],
      );
      expect(store.rows('session'), hasLength(1));
      expect(store.readinessHistory(), hasLength(1));
    });

    test('each account migrates separately', () async {
      final alice = await openStore('alice');
      await alice.migrateLegacyHistory(
          workouts: () async => [legacySession()], readiness: () async => const []);
      expect(await alice.hasMigrated('alice'), isTrue);
      expect(await alice.hasMigrated('bob'), isFalse);
    });

    test('the migration survives a restart', () async {
      final store = await openStore('alice');
      await store.migrateLegacyHistory(
          workouts: () async => [legacySession()],
          readiness: () async => [readiness(DateTime(2026, 12, 1, 6), 71)]);

      final reopened = await openStore('alice');
      expect(reopened.rows('session'), hasLength(1));
      expect(reopened.readinessHistory(), hasLength(1));
      expect(await reopened.hasMigrated('alice'), isTrue);
    });
  });

  group('imported session quality', () {
    test('an archived session gets a readable name and no dangling routine',
        () async {
      final store = await openStore('alice');
      await store.importLegacyWorkout(legacySession());
      final row = store.rows('session').single;
      expect(row['name'], 'Hiit Strength 02');
      expect(row.containsKey('routineId'), isFalse,
          reason: 'the old legacy-plan: id pointed at a routine that never existed');
      expect(row['workoutPlanId'], 'hiit_strength_02');
    });

    test('a session left active is imported as finished history', () async {
      final store = await openStore('alice');
      await store.importLegacyWorkout(legacySession(id: 'l2', status: 'active'));
      final row = store.rows('session').single;
      expect(row['finished'], isTrue,
          reason: 'an unfinished import kept being picked as the active session');
      expect(row['completionStatus'], 'active');
      expect(row['finishedAt'], isNotNull);
    });

    test('round-tripping keeps the archived status', () async {
      final store = await openStore('alice');
      await store.importLegacyWorkout(legacySession(id: 'l3', status: 'active'));
      final restored = workoutSessionFromTrainingRecord(
          store.rows('session').single, 'alice');
      expect(restored!.status, 'active');

      await store.importLegacyWorkout(legacySession(id: 'l4'));
      final completed = workoutSessionFromTrainingRecord(
          store.rows('session').firstWhere((r) => r['id'] == 'legacy:l4'), 'alice');
      expect(completed!.status, 'completed');
    });

    test('an empty plan id still produces a usable name', () {
      expect(legacyWorkoutName(''), 'Archived workout');
      expect(legacyWorkoutName('upper-body_day'), 'Upper Body Day');
    });
  });

  group('canonical readiness', () {
    test('one entity per UTC day, later scores replacing earlier ones', () async {
      final store = await openStore('alice');
      await store.recordReadiness(readiness(DateTime.utc(2026, 12, 1, 6), 60));
      await store.recordReadiness(readiness(DateTime.utc(2026, 12, 1, 21), 72));
      await store.recordReadiness(readiness(DateTime.utc(2026, 12, 2, 6), 80));

      final history = store.readinessHistory();
      expect(history, hasLength(2));
      expect(history.first.score, 80);
      expect(history.last.score, 72, reason: 'the later score for the day wins');
    });

    test('history is newest first and can be limited', () async {
      final store = await openStore('alice');
      for (var day = 1; day <= 5; day++) {
        await store.recordReadiness(readiness(DateTime.utc(2026, 12, day, 6), 50 + day));
      }
      final limited = store.readinessHistory(limit: 2);
      expect(limited.map((s) => s.score), [55, 54]);
    });

    test('readiness survives a restart and keeps its signals', () async {
      final store = await openStore('alice');
      await store.recordReadiness(readiness(DateTime.utc(2026, 12, 1, 6), 71));

      final reopened = await openStore('alice');
      final restored = reopened.readinessHistory().single;
      expect(restored.score, 71);
      expect(restored.hrv, 62);
      expect(restored.restingHr, 54);
      expect(restored.sleepHours, 7.5);
      expect(restored.recommendation, 'Moderate training');
      expect(restored.category, 'Moderate');
    });

    test('a malformed record is skipped rather than failing the history',
        () async {
      expect(readinessScoreFromTrainingRecord({'date': 'not-a-date'}), isNull);
      expect(readinessScoreFromTrainingRecord(const {}), isNull);
    });

    test('readiness and sessions coexist without contaminating each other',
        () async {
      final store = await openStore('alice');
      await store.recordReadiness(readiness(DateTime.utc(2026, 12, 1, 6), 71));
      await store.importLegacyWorkout(legacySession());
      expect(store.rows('session'), hasLength(1));
      expect(store.rows('readiness'), hasLength(1));
      expect(store.readinessHistory(), hasLength(1));
    });
  });
}
