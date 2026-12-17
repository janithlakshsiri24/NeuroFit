import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/workout_plan.dart';
import '../models/readiness_score.dart';
import '../models/user_profile.dart';
import '../models/workout_session.dart';
import '../config/constants.dart';
import 'auth_token.dart';

class ApiService {
  static const String _baseUrl = AppConstants.apiBaseUrl;

  /// Default timeout for every backend call made here.
  ///
  /// Without one, a request to an unreachable backend hangs until the platform
  /// gives up, which left screens spinning with no error to show.
  static const Duration timeout = Duration(seconds: 20);

  String? _authToken;

  /// Overrides the token for a call, used by tests. Normal callers do not set
  /// one: [_headers] fetches the signed-in user's current token.
  void setAuthToken(String token) {
    _authToken = token;
  }

  Future<Map<String, String>> get _headers async {
    if (_authToken != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_authToken',
      };
    }
    return AuthToken.headers();
  }

  Future<WorkoutPlan> fetchDailyWorkout(int readinessScore) async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/workout/recommend?score=$readinessScore'),
          headers: await _headers,
        )
        .timeout(timeout);
    if (response.statusCode == 200) {
      return WorkoutPlan.fromJson(json.decode(response.body));
    }
    throw Exception('Failed to fetch workout: ${response.statusCode}');
  }

  Future<ReadinessScore> calculateReadiness({
    required double? hrv,
    required int? restingHr,
    required double? sleepHours,
    required int? stress,
    double? activeCalories,
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/readiness/calculate'),
          headers: await _headers,
          body: json.encode({
            'hrv_ms': hrv,
            'resting_hr': restingHr,
            'sleep_hours': sleepHours,
            'stress_level': stress,
            'active_calories': activeCalories,
          }),
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('Readiness calculation failed: ${response.statusCode}');
    }
    final data = json.decode(response.body) as Map<String, dynamic>;
    data['activeCalories'] ??= data['active_calories'];
    return ReadinessScore.fromJson(data);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/users/profile'),
          headers: await _headers,
          body: json.encode(profile.toJson()),
        )
        .timeout(timeout);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Profile sync failed: ${response.statusCode}');
    }
  }

  Future<UserProfile> fetchProfile(String userId) async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/users/$userId/profile'),
          headers: await _headers,
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('Profile fetch failed: ${response.statusCode}');
    }
    final data = json.decode(response.body) as Map<String, dynamic>;
    return UserProfile.fromJson({
      'id': data['id'],
      'email': data['email'],
      'displayName': data['display_name'] ?? data['displayName'],
      'age': data['age'],
      'gender': data['gender'],
      'heightCm': data['height_cm'] ?? data['heightCm'],
      'weightKg': data['weight_kg'] ?? data['weightKg'],
      'fitnessGoal': data['fitness_goal'] ?? data['fitnessGoal'],
      'workoutDaysPerWeek':
          data['workout_days_per_week'] ?? data['workoutDaysPerWeek'],
      'activityLevel': data['activity_level'] ?? data['activityLevel'],
      'experienceLevel': data['experience_level'] ?? data['experienceLevel'],
      'isOnboardingComplete':
          data['onboarding_complete'] ?? data['isOnboardingComplete'],
      'createdAt': (data['created_at'] ?? data['createdAt']).toString(),
    });
  }

  Future<void> startWorkoutSession(WorkoutSession session) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/workout/session'),
          headers: await _headers,
          body: json.encode(session.toJson()),
        )
        .timeout(timeout);
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Workout sync failed: ${response.statusCode}');
    }
  }

  Future<void> updateWorkoutSession(WorkoutSession session) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/workout/session/${session.id}'),
          headers: await _headers,
          body: json.encode(session.toJson()),
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('Workout sync failed: ${response.statusCode}');
    }
  }

  Future<void> saveReadinessScore(String userId, ReadinessScore score) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/readiness/score?user_id=$userId'),
          headers: await _headers,
          body: json.encode({
            'hrv_ms': score.hrv,
            'resting_hr': score.restingHr,
            'sleep_hours': score.sleepHours,
            'stress_level': score.stressLevel,
            'active_calories': score.activeCalories,
          }),
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('Readiness sync failed: ${response.statusCode}');
    }
  }

  Future<List<WorkoutSession>> fetchWorkoutHistory(String userId) async {
    const pageSize = 500;
    final sessions = <WorkoutSession>[];
    var offset = 0;
    while (true) {
      final response = await http
          .get(
            Uri.parse(
                '$_baseUrl/users/$userId/history?offset=$offset&limit=$pageSize'),
            headers: await _headers,
          )
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw Exception('Workout history fetch failed: ${response.statusCode}');
      }
      final data = json.decode(response.body) as List;
      sessions.addAll(data.map(
          (item) => WorkoutSession.fromJson(item as Map<String, dynamic>)));
      if (data.length < pageSize) return sessions;
      offset += pageSize;
    }
  }

  Future<Map<String, dynamic>> getPrivacyConsent() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/users/me/privacy-consent'),
          headers: await _headers,
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception(
          'Privacy consent could not be loaded: ${response.statusCode}');
    }
    return Map<String, dynamic>.from(json.decode(response.body) as Map);
  }

  Future<void> savePrivacyConsent({
    required bool healthDataProcessing,
    required String policyVersion,
  }) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/users/me/privacy-consent'),
          headers: await _headers,
          body: json.encode({
            'policy_version': policyVersion,
            'health_data_processing': healthDataProcessing,
          }),
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception(
          'Privacy consent could not be saved: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> exportAccountData() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/users/me/export'),
          headers: await _headers,
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('Account export failed: ${response.statusCode}');
    }
    return Map<String, dynamic>.from(json.decode(response.body) as Map);
  }

  Future<void> deleteAccount() async {
    final response = await http
        .delete(
          Uri.parse('$_baseUrl/users/me'),
          headers: await _headers,
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      final body = json.decode(response.body);
      final detail = body is Map ? body['detail'] : null;
      throw Exception(
          detail ?? 'Account deletion failed: ${response.statusCode}');
    }
  }
}
