import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/constants.dart';
import 'auth_token.dart';

class YouTubeGuidanceResult {
  const YouTubeGuidanceResult({
    required this.videos,
    required this.searchUrl,
    this.message,
  });

  final List<Map<String, String>> videos;
  final String searchUrl;
  final String? message;
}

/// Resolves tutorials from the local cache, YouTube Data API, then the backend.
/// API keys are supplied at build time and are never stored in source or prefs.
class YouTubeService {
  YouTubeService({
    http.Client? client,
    String? apiKey,
    String? apiBaseUrl,
    Future<SharedPreferences> Function()? preferencesProvider,
    Future<Map<String, String>> Function()? backendHeadersProvider,
    this.directTimeout = const Duration(seconds: 5),
    this.backendTimeout = const Duration(seconds: 3),
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ?? AppConstants.youtubeApiKey,
        _apiBaseUrl = apiBaseUrl ?? AppConstants.apiBaseUrl,
        _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance,
        _backendHeadersProvider =
            backendHeadersProvider ?? (() => AuthToken.headers(json: false));

  final http.Client _client;
  final String _apiKey;
  final String _apiBaseUrl;
  final Future<SharedPreferences> Function() _preferencesProvider;
  final Future<Map<String, String>> Function() _backendHeadersProvider;
  final Duration directTimeout;
  final Duration backendTimeout;

  Future<YouTubeGuidanceResult> fetchGuidance(String query,
      {String? issue, bool forceRefresh = false}) async {
    final normalizedQuery = _normalize(query);
    final searchTerms =
        _normalize('$query ${issue ?? ''} proper form tutorial');
    final fallbackUrl = _youtubeSearchUrl(searchTerms);
    if (normalizedQuery.isEmpty) {
      return YouTubeGuidanceResult(
          videos: const [],
          searchUrl: fallbackUrl,
          message: 'Choose an exercise to search for a tutorial.');
    }

    final preferences = await _preferencesProvider();
    final cached = _readCached(preferences, normalizedQuery, fallbackUrl);
    if (!forceRefresh && cached != null) return cached;

    final selected = _readSelected(preferences, normalizedQuery);
    YouTubeGuidanceResult? networkResult;
    if (_apiKey.trim().isNotEmpty) {
      try {
        networkResult = await _searchYouTube(searchTerms, fallbackUrl);
        if (networkResult.videos.isNotEmpty) {
          await _saveCached(preferences, normalizedQuery, networkResult);
          return _withSelected(networkResult, selected);
        }
      } on Exception {
        // Fall through quickly to the configured backend and local results.
      }
    }

    try {
      final backend = await _searchBackend(query, issue, fallbackUrl)
          .timeout(backendTimeout);
      if (backend.videos.isNotEmpty) {
        await _saveCached(preferences, normalizedQuery, backend);
        return _withSelected(backend, selected);
      }
      networkResult ??= backend;
    } on Exception {
      // Offline/device-unreachable backend is expected; use local data below.
    }

    if (selected != null) {
      return YouTubeGuidanceResult(
        videos: [selected],
        searchUrl: networkResult?.searchUrl ?? fallbackUrl,
        message: 'Showing the tutorial saved on this device.',
      );
    }

    return YouTubeGuidanceResult(
      videos: const [],
      searchUrl: networkResult?.searchUrl ?? fallbackUrl,
      message: networkResult?.message ??
          (_apiKey.trim().isEmpty
              ? 'YouTube is offline or this build has no API key. Rebuild with YOUTUBE_API_KEY configured and connect to the internet to load an embedded tutorial.'
              : 'No saved tutorial is available offline. Connect to the internet to load videos.'),
    );
  }

  Future<YouTubeGuidanceResult> _searchYouTube(
      String query, String fallbackUrl) async {
    final response = await _client.get(
      Uri.https('youtube.googleapis.com', '/youtube/v3/search', {
        'part': 'snippet',
        'type': 'video',
        'videoEmbeddable': 'true',
        'maxResults': '5',
        'q': query,
      }),
      headers: {'x-goog-api-key': _apiKey.trim()},
    ).timeout(directTimeout);
    if (response.statusCode != 200) {
      return YouTubeGuidanceResult(
          videos: const [],
          searchUrl: fallbackUrl,
          message: response.statusCode == 403
              ? 'YouTube denied this search. Check that Data API v3 is enabled, the key is allowed for this app, and quota remains.'
              : 'YouTube search failed (HTTP ${response.statusCode}). Check the connection and API key configuration.');
    }
    return _parseYouTubeResponse(response.body, fallbackUrl);
  }

  Future<YouTubeGuidanceResult> _searchBackend(
      String query, String? issue, String fallbackUrl) async {
    final headers = await _backendHeadersProvider();
    final response = await _client.get(
      Uri.parse('$_apiBaseUrl/guidance/videos').replace(queryParameters: {
        'exercise': query,
        if (issue != null) 'issue': issue,
      }),
      headers: headers,
    );
    if (response.statusCode != 200) {
      return YouTubeGuidanceResult(
          videos: const [],
          searchUrl: fallbackUrl,
          message: response.statusCode == 401
              ? 'Sign in to load tutorials from the app server.'
              : 'The app tutorial server is unavailable.');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final parsed = _parseVideoList(data['videos']);
    return YouTubeGuidanceResult(
      videos: parsed,
      searchUrl: data['searchUrl'] as String? ?? fallbackUrl,
      message: data['message'] as String?,
    );
  }

  static YouTubeGuidanceResult _parseYouTubeResponse(
      String body, String fallbackUrl) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final items = data['items'];
    final videos = <Map<String, String>>[];
    if (items is List) {
      for (final item in items.whereType<Map<String, dynamic>>()) {
        final id = item['id'];
        final snippet = item['snippet'];
        if (id is! Map<String, dynamic> || snippet is! Map<String, dynamic>) {
          continue;
        }
        final videoId = id['videoId']?.toString() ?? '';
        if (videoId.isEmpty) continue;
        final thumbnails = snippet['thumbnails'];
        final thumbnailSet =
            thumbnails is Map<String, dynamic> ? thumbnails : const {};
        final thumbnail = (thumbnailSet['high'] ??
            thumbnailSet['medium'] ??
            thumbnailSet['default']) as Map<String, dynamic>?;
        videos.add({
          'videoId': videoId,
          'title': _plainText(snippet['title']?.toString() ?? 'Tutorial'),
          'channel':
              _plainText(snippet['channelTitle']?.toString() ?? 'YouTube'),
          'thumbnail': thumbnail?['url']?.toString() ?? '',
          'url': 'https://www.youtube.com/watch?v=$videoId',
          'source': 'youtube_api',
        });
      }
    }
    return YouTubeGuidanceResult(
        videos: videos,
        searchUrl: fallbackUrl,
        message: videos.isEmpty ? 'No embeddable videos were found.' : null);
  }

  static List<Map<String, String>> _parseVideoList(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map<String, dynamic>>()
        .map((item) =>
            item.map((key, value) => MapEntry(key, value?.toString() ?? '')))
        .where((item) => (item['videoId'] ?? '').isNotEmpty)
        .toList(growable: false);
  }

  static YouTubeGuidanceResult? _readCached(
      SharedPreferences preferences, String query, String fallbackUrl) {
    final raw = preferences.getString(_cacheKey(query));
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return YouTubeGuidanceResult(
        videos: _parseVideoList(decoded['videos']),
        searchUrl: decoded['searchUrl'] as String? ?? fallbackUrl,
        message: decoded['message'] as String?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Map<String, String>? _readSelected(
      SharedPreferences preferences, String query) {
    final raw = preferences.getString('tutorial_$query');
    if (raw == null) return null;
    try {
      final selected = Map<String, String>.from(jsonDecode(raw) as Map);
      return (selected['videoId'] ?? '').isEmpty ? null : selected;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Future<void> _saveCached(SharedPreferences preferences, String query,
      YouTubeGuidanceResult result) async {
    await preferences.setString(
      _cacheKey(query),
      jsonEncode({
        'videos': result.videos,
        'searchUrl': result.searchUrl,
        'message': result.message,
      }),
    );
  }

  static YouTubeGuidanceResult _withSelected(
      YouTubeGuidanceResult result, Map<String, String>? selected) {
    if (selected == null ||
        result.videos.any((video) => video['videoId'] == selected['videoId'])) {
      return result;
    }
    return YouTubeGuidanceResult(
      videos: [selected, ...result.videos],
      searchUrl: result.searchUrl,
      message: result.message,
    );
  }

  static String _cacheKey(String query) => 'tutorial_results_$query';

  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String _youtubeSearchUrl(String query) =>
      Uri.https('www.youtube.com', '/results', {'search_query': query})
          .toString();

  static String _plainText(String value) =>
      value.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&amp;', '&');

  Future<List<Map<String, String>>> fetchRecommendedVideos(String query,
      {String? issue}) async {
    final result = await fetchGuidance(query, issue: issue);
    if (result.videos.isEmpty) {
      throw Exception(result.message ?? 'No in-app tutorial was found.');
    }
    return result.videos;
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
