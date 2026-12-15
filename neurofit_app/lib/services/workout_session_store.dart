import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/readiness_score.dart';
import '../models/workout_session.dart';
import 'api_service.dart';

/// Stores workout history on-device first and mirrors it to the FastAPI
/// service, which persists sessions and biometric scores in MongoDB.
class WorkoutSessionStore {
  static const _databaseName = 'neurofit.db';
  static const _tableName = 'workout_sessions';
  static const _readinessTableName = 'readiness_scores';
  static const _preferencesPrefix = 'neurofit_workout_sessions_';
  static const _readinessPreferencesPrefix = 'neurofit_readiness_scores_';
  final ApiService _apiService = ApiService();

  Future<Database>? _databaseFuture;

  bool get _usesSqlite =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<Database> get _database => _databaseFuture ??= _openDatabase();

  Future<Database> _openDatabase() async {
    final path = '${await getDatabasesPath()}/$_databaseName';
    return openDatabase(
      path,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            start_time TEXT NOT NULL,
            payload TEXT NOT NULL
          )
        ''');
        await database.execute(
          'CREATE INDEX workout_sessions_user_start '
          'ON $_tableName(user_id, start_time DESC)',
        );
        await database.execute('''
          CREATE TABLE $_readinessTableName (
            user_id TEXT NOT NULL,
            date TEXT NOT NULL,
            payload TEXT NOT NULL,
            PRIMARY KEY (user_id, date)
          )
        ''');
      },
    );
  }

  Future<void> saveReadinessScore(String userId, ReadinessScore score) async {
    final payload = score.toJson();
    if (_usesSqlite) {
      final database = await _database;
      await database.insert(
        _readinessTableName,
        {
          'user_id': userId,
          'date': score.date.toIso8601String(),
          'payload': jsonEncode(payload),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_readinessPreferencesPrefix$userId';
      final values = prefs.getStringList(key) ?? <String>[];
      values.removeWhere((value) {
        try {
          return ReadinessScore.fromJson(jsonDecode(value)).date == score.date;
        } catch (_) {
          return false;
        }
      });
      values.add(jsonEncode(payload));
      await prefs.setStringList(key, values);
    }

    final user = _firebaseUser;
    if (user == null || user.uid != userId) return;
    try {
      final token = await user.getIdToken();
      if (token == null) return;
      _apiService.setAuthToken(token);
      await _apiService.saveReadinessScore(userId, score);
    } catch (error) {
      debugPrint('Readiness score saved locally; API sync unavailable: $error');
    }
  }

  Future<List<WorkoutSession>> historyFor(String userId) async {
    final local = await _readLocal(userId);
    final user = _firebaseUser;
    if (user == null || user.uid != userId) return local;
    try {
      final token = await user.getIdToken();
      if (token == null) return local;
      _apiService.setAuthToken(token);
      final remote = await _apiService.fetchWorkoutHistory(userId);
      for (final session in remote) {
        await _saveLocally(session);
      }
      final merged = {for (final session in local) session.id: session};
      for (final session in remote) {
        merged[session.id] = session;
      }
      return merged.values.toList()
        ..sort((a, b) => b.startTime.compareTo(a.startTime));
    } catch (error) {
      debugPrint('Workout history API unavailable: $error');
      return local;
    }
  }

  Future<List<ReadinessScore>> readinessHistoryFor(String userId) async {
    final List<String> values;
    if (_usesSqlite) {
      final database = await _database;
      final rows = await database.query(_readinessTableName,
          where: 'user_id = ?',
          whereArgs: [userId],
          orderBy: 'date DESC',
          limit: 100);
      values = rows.map((row) => row['payload'] as String).toList();
    } else {
      final prefs = await SharedPreferences.getInstance();
      values = prefs.getStringList('$_readinessPreferencesPrefix$userId') ?? [];
    }
    final scores = <ReadinessScore>[];
    for (final value in values) {
      try {
        scores.add(
            ReadinessScore.fromJson(jsonDecode(value) as Map<String, dynamic>));
      } catch (_) {/* Skip damaged local rows. */}
    }
    return scores..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<Map<String, dynamic>> exportLocalFor(String userId) async => {
        'workouts': (await _readLocal(userId))
            .map((session) => session.toJson())
            .toList(),
        'readiness': (await readinessHistoryFor(userId))
            .map((score) => score.toJson())
            .toList(),
      };

  Future<void> deleteLocalFor(String userId) async {
    if (_usesSqlite) {
      final database = await _database;
      await database
          .delete(_tableName, where: 'user_id = ?', whereArgs: [userId]);
      await database.delete(_readinessTableName,
          where: 'user_id = ?', whereArgs: [userId]);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_preferencesPrefix$userId');
    await prefs.remove('$_readinessPreferencesPrefix$userId');
  }

  Future<void> _saveLocally(WorkoutSession session) async {
    if (_usesSqlite) {
      final database = await _database;
      await database.insert(
        _tableName,
        {
          'id': session.id,
          'user_id': session.userId,
          'start_time': session.startTime.toIso8601String(),
          'payload': jsonEncode(session.toJson()),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final key = '$_preferencesPrefix${session.userId}';
    final sessions = prefs.getStringList(key) ?? <String>[];
    sessions.removeWhere((value) {
      try {
        return WorkoutSession.fromJson(jsonDecode(value)).id == session.id;
      } catch (_) {
        return false;
      }
    });
    sessions.add(jsonEncode(session.toJson()));
    await prefs.setStringList(key, sessions);
  }

  Future<List<WorkoutSession>> _readLocal(String userId) async {
    if (_usesSqlite) {
      final database = await _database;
      final rows = await database.query(
        _tableName,
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'start_time DESC',
      );
      return rows
          .map((row) => WorkoutSession.fromJson(
              jsonDecode(row['payload']! as String) as Map<String, dynamic>))
          .toList();
    }

    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList('$_preferencesPrefix$userId') ?? [];
    return values
        .map((value) =>
            WorkoutSession.fromJson(jsonDecode(value) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
  }

  User? get _firebaseUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }
}
