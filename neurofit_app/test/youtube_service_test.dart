import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neurofit_app/services/youtube_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('direct search sends embeddable query and parses YouTube results',
      () async {
    http.Request? captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
          jsonEncode({
            'items': [
              {
                'id': {'videoId': 'verified-id'},
                'snippet': {
                  'title': 'Pullover & form',
                  'channelTitle': 'Exercise Channel',
                  'thumbnails': {
                    'high': {'url': 'https://img.youtube.com/thumb.jpg'}
                  }
                }
              },
              {
                'id': {},
                'snippet': {'title': 'Ignore result without video ID'}
              }
            ]
          }),
          200);
    });
    final service = YouTubeService(
      client: client,
      apiKey: 'test-only-key',
      preferencesProvider: SharedPreferences.getInstance,
    );

    final result = await service.fetchGuidance('Dumbbell Pullover');

    expect(captured!.url.host, 'youtube.googleapis.com');
    expect(captured!.url.path, '/youtube/v3/search');
    expect(captured!.url.queryParameters, {
      'part': 'snippet',
      'type': 'video',
      'videoEmbeddable': 'true',
      'maxResults': '5',
      'q': 'dumbbell pullover proper form tutorial',
    });
    expect(captured!.headers['x-goog-api-key'], 'test-only-key');
    expect(result.videos, hasLength(1));
    expect(result.videos.single['videoId'], 'verified-id');
    expect(result.videos.single['title'], 'Pullover & form');
    expect(result.videos.single['channel'], 'Exercise Channel');
    expect(
        result.videos.single['thumbnail'], 'https://img.youtube.com/thumb.jpg');
    expect(result.videos.single['source'], 'youtube_api');

    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getString('tutorial_results_dumbbell pullover');
    expect(cached, isNotNull);
    expect(cached, isNot(contains('test-only-key')));
  });

  test('cached search results return without making a network request',
      () async {
    SharedPreferences.setMockInitialValues({
      'tutorial_results_squat': jsonEncode({
        'videos': [
          {'videoId': 'cached-id', 'title': 'Saved squat tutorial'}
        ],
        'searchUrl': 'https://www.youtube.com/results?search_query=squat',
      }),
    });
    var requests = 0;
    final service = YouTubeService(
      apiKey: 'test-only-key',
      client: MockClient((_) async {
        requests++;
        throw StateError('Cached content should avoid network');
      }),
    );

    final result = await service.fetchGuidance('Squat');

    expect(requests, 0);
    expect(result.videos.single['videoId'], 'cached-id');
    expect(result.videos.single['title'], 'Saved squat tutorial');
  });

  test('backend results are used when direct YouTube lookup is unavailable',
      () async {
    final client = MockClient((request) async {
      if (request.url.host == 'youtube.googleapis.com') {
        return http.Response('unavailable', 403);
      }
      expect(request.url.path, '/api/guidance/videos');
      expect(request.url.queryParameters['exercise'], 'Plank');
      return http.Response(
          jsonEncode({
            'status': 'ready',
            'videos': [
              {'videoId': 'server-id', 'title': 'Saved server tutorial'}
            ]
          }),
          200);
    });
    final service = YouTubeService(
      client: client,
      apiKey: 'test-only-key',
      apiBaseUrl: 'https://api.example.test/api',
      backendHeadersProvider: () async => const {},
    );

    final result = await service.fetchGuidance('Plank');

    expect(result.videos.single['videoId'], 'server-id');
  });

  test('saved selected tutorial is returned after offline search failures',
      () async {
    SharedPreferences.setMockInitialValues({
      'tutorial_bent-over row': jsonEncode({
        'videoId': 'saved-id',
        'title': 'Saved row tutorial',
      }),
    });
    final service = YouTubeService(
      client: MockClient((_) async => throw const SocketException('offline')),
      apiKey: 'test-only-key',
      apiBaseUrl: 'https://offline.example.test/api',
      directTimeout: const Duration(milliseconds: 20),
      backendTimeout: const Duration(milliseconds: 20),
      backendHeadersProvider: () async => const {},
    );

    final result =
        await service.fetchGuidance('Bent-Over Row', forceRefresh: true);

    expect(result.videos.single['videoId'], 'saved-id');
    expect(result.message, contains('saved on this device'));
  });

  test('both network lookups time out and reuse the locally saved tutorial',
      () async {
    SharedPreferences.setMockInitialValues({
      'tutorial_lunge': jsonEncode({
        'videoId': 'saved-lunge-id',
        'title': 'Saved lunge tutorial',
      }),
    });
    var requests = 0;
    final service = YouTubeService(
      client: MockClient((_) async {
        requests++;
        await Future<void>.delayed(const Duration(milliseconds: 40));
        return http.Response('{}', 200);
      }),
      apiKey: 'test-only-key',
      apiBaseUrl: 'https://slow.example.test/api',
      directTimeout: const Duration(milliseconds: 2),
      backendTimeout: const Duration(milliseconds: 2),
      backendHeadersProvider: () async => const {},
    );

    final result = await service.fetchGuidance('Lunge', forceRefresh: true);

    expect(requests, 2);
    expect(result.videos.single['videoId'], 'saved-lunge-id');
  });

  test('without key or cache, offline result has a usable YouTube search URL',
      () async {
    final service = YouTubeService(
      client: MockClient((_) async => throw const SocketException('offline')),
      apiKey: '',
      apiBaseUrl: 'https://offline.example.test/api',
      backendTimeout: const Duration(milliseconds: 20),
      backendHeadersProvider: () async => const {},
    );

    final result = await service.fetchGuidance('Jumping Jacks');

    expect(result.videos, isEmpty);
    expect(result.searchUrl, contains('www.youtube.com/results'));
    expect(result.searchUrl, contains('jumping+jacks+proper+form+tutorial'));
    expect(result.message, contains('offline'));
  });
}
