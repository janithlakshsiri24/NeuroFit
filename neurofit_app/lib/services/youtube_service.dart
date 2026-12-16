import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/constants.dart';
import 'auth_token.dart';

class YouTubeService {
  Future<List<Map<String, String>>> fetchRecommendedVideos(String query,
      {String? issue}) async {
    final response = await http
        .get(
            Uri.parse('${AppConstants.apiBaseUrl}/guidance/videos').replace(
                queryParameters: {
                  'exercise': query,
                  if (issue != null) 'issue': issue
                }),
            // The route spends the operator's YouTube quota, so it requires a
            // signed-in caller.
            headers: await AuthToken.headers(json: false))
        .timeout(const Duration(seconds: 25));
    if (response.statusCode == 401) {
      throw Exception('Sign in to search tutorials.');
    }
    if (response.statusCode == 429) {
      throw Exception('Too many tutorial searches. Wait a moment and retry.');
    }
    if (response.statusCode != 200)
      throw Exception('Tutorial lookup unavailable');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'ready' && data['status'] != 'empty') {
      final reason = data['reason'];
      final message = switch (reason) {
        'quotaExceeded' || 'dailyLimitExceeded' =>
          'This exercise has no saved tutorial yet. YouTube search quota is exhausted. Try again after the quota resets.',
        'rateLimitExceeded' =>
          'This exercise has no saved tutorial yet. YouTube is limiting searches. Try again later.',
        'network' => 'The server cannot reach YouTube. Check its internet connection and retry.',
        _ => data['status'] == 'busy'
            ? 'Tutorial search is busy. Wait a few seconds and retry.'
            : data['status'] == 'not_configured'
                ? 'YouTube tutorials are not configured on the server yet.'
                : 'Tutorial search failed. Check the backend API configuration.',
      };
      throw Exception(message);
    }
    return (data['videos'] as List)
        .map((item) => (item as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, value.toString())))
        .toList();
  }

  Future<Map<String, String>> searchExerciseTutorial(String exerciseName,
      {String? issue}) async {
    try {
      final videos = await fetchRecommendedVideos(exerciseName, issue: issue);
      if (videos.isNotEmpty) return videos.first;
    } catch (_) {}
    return {'title': 'Tutorial unavailable', 'source': 'unavailable'};
  }
}
