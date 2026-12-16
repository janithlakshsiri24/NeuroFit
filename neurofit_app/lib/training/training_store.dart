import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../config/constants.dart';
import '../models/readiness_score.dart';
import '../models/workout_session.dart';
import 'weekly_plan_recalibration.dart';
import 'workout_session_adapter.dart';

typedef Record = Map<String, dynamic>;

/// Edits are immutable events. Entity fields merge independently; same-field
/// conflicts keep both alternatives until the user chooses a new value.
class TrainingStore extends ChangeNotifier {
  /// Identifier used when nobody is signed in.
  ///
  /// Three spellings used to be in circulation — `local-user`, `offline-local`
  /// and `offline_demo_<id>` — and only one of them was recognised by the sync
  /// skip-list, so demo users ran seven failing sync attempts. Rows written
  /// under the older spellings are adopted in [initialize].
  static const String offlineAccountId = 'offline-local';
  static const List<String> _legacyOfflineIds = ['local-user'];

  /// The account whose data to read and write, given a signed-in user id.
  static String accountIdFor(String? signedInId) =>
      (signedInId == null || signedInId.isEmpty)
          ? offlineAccountId
          : signedInId;

  /// True when this account exists only on the device and cannot sync.
  static bool isOfflineAccountId(String id) =>
      id.isEmpty || id == offlineAccountId || id.startsWith('offline_demo_');

  bool get isOfflineAccount => isOfflineAccountId(uid);

  Database? _db;
  String uid = '';
  String device = '';
  bool ready = false;
  bool syncing = false;
  String? syncMessage;
  List<Record> catalog = [];
  final Map<String, Record> _events = {};
  final Map<String, Record> _entities = {};
  final List<Record> conflicts = [];
  int _clock = 0;
  Set<String> _synced = {};
  String? _cursor;
  int _generation = 0;
  Timer? _retryTimer;
  int _retryAttempts = 0;

  @visibleForTesting
  static Duration syncRetryDelay(int failedAttempts) {
    final exponent = (failedAttempts - 1).clamp(0, 6);
    return Duration(seconds: min(300, 5 * (1 << exponent)));
  }

  String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
  int get pending => _events.keys.where((id) => !_synced.contains(id)).length;
  List<Record> rows(String kind) => _entities.values
      .where((e) => e['kind'] == kind && e['deleted'] != true)
      .toList();

  Future<WeeklyPlanRecalibration> recalibrateWeek(
      List<ReadinessScore> readiness,
      {DateTime? now}) async {
    if (!ready) throw StateError('Training storage is not ready');
    final result = recalibrateWeeklyPlan(
      routines: rows('routine'),
      sessions: rows('session'),
      readiness: readiness,
      now: now,
    );
    for (final adjustment in result.adjustments) {
      final routineId = adjustment['routineId'] as String;
      final fields = Map<String, dynamic>.from(adjustment['fields'] as Map)
        ..['recalibrationReason'] = adjustment['reason']
        ..['recalibratedAt'] = (now ?? DateTime.now()).toIso8601String();
      await edit('routine', routineId, fields);
    }
    return result;
  }

  Future<void> importLegacyWorkout(WorkoutSession session) async {
    if (!ready) throw StateError('Training storage is not ready');
    final id = legacyWorkoutEntityId(session);
    if (_entities.containsKey(id)) return;
    await edit('session', id, legacyWorkoutFields(session));
  }

  /// Canonical readiness entity id: one per UTC calendar day, matching the
  /// key the backend stores so the two cannot drift apart.
  static String readinessEntityId(DateTime date) =>
      'readiness:${date.toUtc().toIso8601String().substring(0, 10)}';

  /// Records a readiness score in the canonical store.
  ///
  /// Readiness used to live only in the legacy store, which is why Progress,
  /// the weekly recalibration and the health provider each read it from a
  /// different place.
  Future<void> recordReadiness(ReadinessScore score,
      {String source = 'health_connect'}) async {
    if (!ready) throw StateError('Training storage is not ready');
    await edit('readiness', readinessEntityId(score.date), {
      'date': score.date.toIso8601String(),
      'score': score.score,
      // `category` is derived from the score, so it is not stored: a copy
      // could only ever disagree with it.
      'recommendation': score.recommendation,
      'hrv': score.hrv,
      'restingHr': score.restingHr,
      'sleepHours': score.sleepHours,
      'stressLevel': score.stressLevel,
      'recoveryQuality': score.recoveryQuality,
      'signalsUsed': score.signalsUsed,
      'signalsMissing': score.signalsMissing,
      'source': source,
    });
  }

  /// Readiness history from the canonical store, newest first.
  List<ReadinessScore> readinessHistory({int? limit}) {
    final scores = rows('readiness')
        .map(readinessScoreFromTrainingRecord)
        .whereType<ReadinessScore>()
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return limit == null ? scores : scores.take(limit).toList();
  }

  /// Imports the legacy stores once per account, then records that it is done.
  ///
  /// This used to run on every visit to the Progress screen, re-paging the
  /// whole remote history and rewriting legacy rows each time. Returns true
  /// when it performed the migration on this call.
  Future<bool> migrateLegacyHistory({
    required Future<List<WorkoutSession>> Function() workouts,
    required Future<List<ReadinessScore>> Function() readiness,
  }) async {
    if (!ready || uid.isEmpty) return false;
    final account = uid;
    final prefs = await SharedPreferences.getInstance();
    final marker = 'trainingMigrated:$account';
    if (prefs.getBool(marker) == true) return false;
    try {
      for (final session in await workouts()) {
        if (uid != account) return false;
        await importLegacyWorkout(session);
      }
      for (final score in await readiness()) {
        if (uid != account) return false;
        final id = readinessEntityId(score.date);
        if (_entities.containsKey(id)) continue;
        await recordReadiness(score, source: 'legacy_archive');
      }
    } catch (error) {
      // Leave the marker unset so the migration is retried; a partial import
      // is harmless because every entity id is stable and deduplicated.
      debugPrint('Legacy training history could not be migrated: $error');
      return false;
    }
    await prefs.setBool(marker, true);
    return true;
  }

  @visibleForTesting
  Future<bool> hasMigrated(String account) async =>
      (await SharedPreferences.getInstance())
          .getBool('trainingMigrated:$account') ==
      true;

  Future<void> recordFormEvent({
    required String exerciseName,
    required String issue,
    required String correction,
    required String severity,
    String? sessionId,
    DateTime? at,
  }) async {
    if (!ready || uid.isEmpty) {
      throw StateError('Training storage is not ready for form history');
    }
    final linkedSession = sessionId ?? _activeSessionId();
    final id = newId();
    await edit('form_event', id, {
      'exerciseName': exerciseName,
      'issue': issue,
      'correction': correction,
      'severity': severity,
      'recordedAt': (at ?? DateTime.now()).toIso8601String(),
      'source': 'on_device_pose',
      if (linkedSession != null) 'sessionId': linkedSession,
    });
  }

  String? _activeSessionId() {
    final active = rows('session')
        .where((session) =>
            session['finished'] != true && session['abandoned'] != true)
        .toList()
      ..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
    return active.isEmpty ? null : active.first['id'] as String?;
  }

  List<Record> formHistory({String? sessionId, int limit = 100}) {
    final events = rows('form_event')
        .where((event) => sessionId == null || event['sessionId'] == sessionId)
        .toList()
      ..sort((a, b) => '${b['recordedAt']}'.compareTo('${a['recordedAt']}'));
    return events.take(limit).toList();
  }

  Record? entity(String id) => _entities[id];
  List<Record> get exercises => [...catalog, ...rows('exercise')];

  Future<void> initialize(String userId) async {
    if (ready && uid == userId) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempts = 0;
    final generation = ++_generation;
    ready = false;
    uid = userId;
    _events.clear();
    _entities.clear();
    _synced = {};
    _clock = 0;
    _cursor = null;
    final prefs = await SharedPreferences.getInstance();
    if (generation != _generation) return;
    device = prefs.getString('trainingDevice') ?? newId();
    await prefs.setString('trainingDevice', device);
    _cursor = prefs.getString('trainingCursor:$uid');
    if (catalog.isEmpty) catalog = await _loadCatalog();
    if (generation != _generation) return;
    _db ??= await openDatabase(
        '${await getDatabasesPath()}/neurofit_training.db',
        version: 1, onCreate: (db, _) async {
      await db.execute(
          'CREATE TABLE edits (uid TEXT NOT NULL, id TEXT NOT NULL, payload TEXT NOT NULL, synced INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(uid,id))');
    });
    await _adoptLegacyOfflineRows(userId);
    final saved =
        await _db!.query('edits', where: 'uid = ?', whereArgs: [userId]);
    if (generation != _generation) return;
    for (final row in saved) {
      final event =
          Map<String, dynamic>.from(jsonDecode(row['payload'] as String));
      _events[event['id'] as String] = event;
      if (row['synced'] == 1) _synced.add(event['id'] as String);
    }
    _rebuild();
    ready = true;
    notifyListeners();
  }

  /// The exercise catalog is a 16 MB asset that never changes at runtime, so
  /// it is read and decoded once per process and shared by every store
  /// instance. Each instance used to re-read and re-parse the whole file.
  static List<Record>? _catalogCache;
  static Future<List<Record>>? _catalogLoad;

  @visibleForTesting
  static set catalogForTesting(List<Record> value) => _catalogCache = value;

  static Future<List<Record>> loadExerciseCatalog() => _loadCatalog();

  static Future<List<Record>> _loadCatalog() async {
    final cached = _catalogCache;
    if (cached != null) return cached;
    return _catalogLoad ??= () async {
      try {
        final raw = await rootBundle.loadString('assets/data/exercises.json');
        final parsed = (jsonDecode(raw) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _catalogCache = parsed;
        return parsed;
      } catch (error) {
        // A missing or unreadable catalog must not stop training storage from
        // opening: the user's own exercises and history do not depend on it.
        debugPrint('Exercise catalog unavailable: $error');
        _catalogCache = const [];
        return const <Record>[];
      } finally {
        _catalogLoad = null;
      }
    }();
  }

  /// Moves rows written under an older offline identifier onto the canonical
  /// one, so a device that trained before this change keeps its history.
  ///
  /// Only runs for the offline account, and only for rows the canonical
  /// identifier does not already hold.
  Future<void> _adoptLegacyOfflineRows(String userId) async {
    if (userId != offlineAccountId) return;
    for (final legacy in _legacyOfflineIds) {
      final rows = await _db!.query('edits',
          columns: ['id'], where: 'uid = ?', whereArgs: [legacy], limit: 1);
      if (rows.isEmpty) continue;
      await _db!.update('edits', {'uid': userId},
          where: 'uid = ? AND id NOT IN (SELECT id FROM edits WHERE uid = ?)',
          whereArgs: [legacy, userId]);
      await _db!.delete('edits', where: 'uid = ?', whereArgs: [legacy]);
    }
  }

  void _rebuild() {
    _entities.clear();
    conflicts.clear();
    final writes = <String, Record>{};
    final events = _events.values.toList()
      ..sort((a, b) {
        final clock = (a['clock'] as int).compareTo(b['clock'] as int);
        return clock != 0
            ? clock
            : '${a['device']}:${a['id']}'
                .compareTo('${b['device']}:${b['id']}');
      });
    for (final event in events) {
      _clock = max(_clock, event['clock'] as int);
      final id = event['entity'] as String;
      final entity =
          _entities.putIfAbsent(id, () => {'id': id, 'kind': event['kind']});
      final fields = Map<String, dynamic>.from(event['fields'] as Map);
      final base = Map<String, dynamic>.from(event['base'] as Map? ?? {});
      for (final entry in fields.entries) {
        final key = '$id:${entry.key}';
        final previous = writes[key];
        if (previous != null &&
            previous['device'] != event['device'] &&
            jsonEncode(entity[entry.key]) != jsonEncode(base[entry.key]) &&
            jsonEncode(entity[entry.key]) != jsonEncode(entry.value)) {
          conflicts.add({
            'entity': id,
            'kind': event['kind'],
            'field': entry.key,
            'left': entity[entry.key],
            'right': entry.value
          });
        }
        // A deliberate edit based on the current value resolves prior alternatives.
        if (jsonEncode(entity[entry.key]) == jsonEncode(base[entry.key])) {
          conflicts
              .removeWhere((c) => c['entity'] == id && c['field'] == entry.key);
        }
        entity[entry.key] = entry.value;
        writes[key] = event;
      }
    }
  }

  Future<void> edit(String kind, String id, Record fields) async {
    if (!ready) throw StateError('Training storage is not ready');
    if (fields.containsKey('id') || fields.containsKey('kind')) {
      throw const FormatException('Reserved entity fields');
    }
    final account = uid;
    final previous = _entities[id] ?? {};
    final event = <String, dynamic>{
      'id': newId(),
      'entity': id,
      'kind': kind,
      'device': device,
      'clock': ++_clock,
      'fields': fields,
      'base': {for (final key in fields.keys) key: previous[key]}
    };
    await _db!.insert('edits', {
      'uid': account,
      'id': event['id'],
      'payload': jsonEncode(event),
      'synced': 0
    });
    if (uid != account) return;
    _events[event['id'] as String] = event;
    _rebuild();
    notifyListeners();
  }

  Future<Record> request(String path,
      {Record? body, bool authenticated = true}) async {
    String? token;
    if (authenticated) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid)
        throw StateError('Sign in to connect to the server');
      token = await user.getIdToken();
    }
    final uri = Uri.parse('${AppConstants.apiBaseUrl}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token'
    };
    final response = body == null
        ? await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15))
        : await http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 70));
    if (response.statusCode >= 400) {
      final data = jsonDecode(response.body);
      throw StateError(data is Map
          ? '${data['detail']}'
          : 'Server error ${response.statusCode}');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<void> sync() async {
    if (syncing || !ready) return;
    syncing = true;
    syncMessage = null;
    notifyListeners();
    final account = uid;
    try {
      final unsent =
          _events.values.where((e) => !_synced.contains(e['id'])).toList();
      for (var i = 0; i < unsent.length; i += 500) {
        final batch = unsent.skip(i).take(500).toList();
        final response =
            await request('/training/sync', body: {'operations': batch});
        if (account != uid) return;
        for (final id in response['accepted'] as List) {
          _synced.add(id as String);
          await _db!.update('edits', {'synced': 1},
              where: 'uid = ? AND id = ?', whereArgs: [account, id]);
        }
      }
      bool more;
      do {
        final response = await request(
            '/training/sync${_cursor == null ? '' : '?after=$_cursor'}');
        if (account != uid) return;
        for (final raw in response['operations'] as List) {
          final event = Map<String, dynamic>.from(raw as Map);
          await _db!.insert(
              'edits',
              {
                'uid': account,
                'id': event['id'],
                'payload': jsonEncode(event),
                'synced': 1
              },
              conflictAlgorithm: ConflictAlgorithm.ignore);
          _events[event['id'] as String] = event;
          _synced.add(event['id'] as String);
        }
        _cursor = response['cursor'] as String?;
        if (_cursor != null)
          await (await SharedPreferences.getInstance())
              .setString('trainingCursor:$account', _cursor!);
        more = response['hasMore'] == true;
      } while (more);
      _rebuild();
      syncMessage = conflicts.isEmpty
          ? 'Training is synchronized'
          : '${conflicts.length} edit conflicts need review';
      _retryAttempts = 0;
      _retryTimer?.cancel();
      _retryTimer = null;
    } catch (error) {
      syncMessage = 'Saved on this phone. Sync: $error';
      _scheduleSyncRetry(account);
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> autoSync() async {
    // Offline and demo accounts have no server identity, so syncing them can
    // only fail. The old check knew one of the three spellings in use.
    if (syncing || !ready || isOfflineAccount) return;
    try {
      await sync();
    } catch (_) {}
  }

  void _scheduleSyncRetry(String account) {
    if (!ready ||
        uid != account ||
        isOfflineAccountId(account) ||
        _retryAttempts >= 7) return;
    _retryTimer?.cancel();
    _retryAttempts++;
    final generation = _generation;
    _retryTimer = Timer(syncRetryDelay(_retryAttempts), () {
      _retryTimer = null;
      if (generation == _generation && uid == account && ready) {
        autoSync();
      }
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
    super.dispose();
  }

  List<Record> items(Record routine) => routine.entries
      .where((e) => e.key.startsWith('item:') && e.value != null)
      .map((e) => <String, dynamic>{
            ...Map<String, dynamic>.from(e.value as Map),
            'itemId': e.key
          })
      .toList()
    ..sort((a, b) => (a['order'] as num).compareTo(b['order'] as num));
  List<Record> sets(Record session) => session.entries
      .where((e) => e.key.startsWith('set:') && e.value != null)
      .map((e) => <String, dynamic>{
            ...Map<String, dynamic>.from(e.value as Map),
            'setId': e.key
          })
      .toList();
  Record? exercise(String id) {
    for (final e in exercises) {
      if (e['id'] == id) return e;
    }
    return null;
  }

  List<Record> historySets(String exerciseId) => rows('session')
      .expand(sets)
      .where((s) => s['exerciseId'] == exerciseId && s['type'] != 'warmup')
      .toList();
  double bestWeight(String exerciseId) => historySets(exerciseId)
      .fold(0.0, (v, s) => max(v, (s['weight'] as num?)?.toDouble() ?? 0));
  double estimatedMax(Record set) {
    final reps = (set['reps'] as num?)?.toInt() ?? 0;
    final weight = (set['weight'] as num?)?.toDouble() ?? 0;
    return reps < 1 || reps > 12 || weight <= 0
        ? 0
        : reps == 1
            ? weight
            : weight * (1 + reps / 30);
  }

  Record? lastSet(String exerciseId) {
    final list = historySets(exerciseId)
      ..sort((a, b) => '${a['at']}'.compareTo('${b['at']}'));
    return list.isEmpty ? null : list.last;
  }

  Future<void> starter(String split) async {
    final definitions = switch (split) {
      'Push/Pull/Legs' => [
          (
            'Push',
            1,
            [
              'barbell bench press',
              'dumbbell seated shoulder press',
              'cable pushdown'
            ]
          ),
          (
            'Pull',
            3,
            [
              'barbell bent over row',
              'assisted pull-up',
              'dumbbell biceps curl'
            ]
          ),
          ('Legs', 5, ['barbell full squat', 'barbell deadlift', 'calf raise'])
        ],
      'Upper/Lower' => [
          ('Upper', 1, ['barbell bench press', 'barbell bent over row']),
          ('Lower', 2, ['barbell full squat', 'barbell deadlift']),
          ('Upper', 4, ['dumbbell seated shoulder press', 'assisted pull-up']),
          ('Lower', 5, ['barbell full squat', 'calf raise'])
        ],
      '5×5' => [
          (
            '5×5 A',
            1,
            [
              'barbell full squat',
              'barbell bench press',
              'barbell bent over row'
            ]
          ),
          (
            '5×5 B',
            3,
            [
              'barbell full squat',
              'barbell standing wide military press',
              'barbell deadlift'
            ]
          ),
          (
            '5×5 A',
            5,
            [
              'barbell full squat',
              'barbell bench press',
              'barbell bent over row'
            ]
          )
        ],
      _ => [
          (
            'Full Body',
            1,
            [
              'barbell full squat',
              'barbell bench press',
              'barbell bent over row'
            ]
          ),
          (
            'Full Body',
            3,
            [
              'barbell full squat',
              'dumbbell seated shoulder press',
              'assisted pull-up'
            ]
          ),
          (
            'Full Body',
            5,
            ['barbell deadlift', 'barbell bench press', 'dumbbell biceps curl']
          )
        ],
    };
    for (final (name, day, names) in definitions) {
      final id = newId();
      final fields = <String, dynamic>{
        'name': name,
        'weekday': day,
        'deload': false,
        'progression': 'double',
        'rest': 90
      };
      for (var i = 0; i < names.length; i++) {
        final matches = catalog.where((e) => '${e['name']}'.contains(names[i]));
        if (matches.isEmpty)
          throw StateError('Exercise template not found: ${names[i]}');
        fields['item:${newId()}'] = {
          'exerciseId': matches.first['id'],
          'order': i,
          'sets': split == '5×5' ? 5 : 3,
          'reps': split == '5×5' ? 5 : 10,
          'rest': 90,
          'group': '',
          'mode': 'reps'
        };
      }
      await edit('routine', id, fields);
    }
  }

  Record export() => {
        'format': 'neurofit-training',
        'version': 1,
        'uid': uid,
        'exportedAt': DateTime.now().toIso8601String(),
        'entities': _entities.values.toList(),
        'operations': _events.values.toList(),
      };

  Future<void> deleteLocalFor(String userId) async {
    if (!ready || uid != userId) await initialize(userId);
    await _db!.delete('edits', where: 'uid = ?', whereArgs: [userId]);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('trainingCursor:$userId');
    if (uid == userId) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _retryAttempts = 0;
      _events.clear();
      _entities.clear();
      _synced.clear();
      conflicts.clear();
      _cursor = null;
      ready = false;
      notifyListeners();
    }
  }
}

Record calculatePlates(double target, double bar, List<double> plates) {
  if (target < bar) return {'pairs': <double>[], 'remainder': target - bar};
  final limit = ((target - bar) * 500).round();
  if (limit > 1000000 || plates.length > 100)
    throw const FormatException('Plate inventory or load is too large');
  final combinations = <int, List<double>>{0: []};
  for (final plate in plates.toList()..sort((a, b) => b.compareTo(a))) {
    final grams = (plate * 1000).round();
    if (grams <= 0) continue;
    for (final entry in combinations.entries.toList()) {
      final sum = entry.key + grams;
      if (sum <= limit &&
          (!combinations.containsKey(sum) ||
              combinations[sum]!.length > entry.value.length + 1)) {
        combinations[sum] = [...entry.value, plate];
      }
    }
  }
  final best = combinations.keys.reduce(max);
  return {'pairs': combinations[best], 'remainder': (limit - best) / 500};
}
