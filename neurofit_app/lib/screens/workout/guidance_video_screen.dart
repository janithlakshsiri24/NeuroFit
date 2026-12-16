import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/youtube_service.dart';
import 'youtube_tutorial_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GuidanceVideoScreen extends StatefulWidget {
  final String exerciseName;
  const GuidanceVideoScreen({super.key, required this.exerciseName});
  @override
  State<GuidanceVideoScreen> createState() => _GuidanceVideoScreenState();
}

class _GuidanceVideoScreenState extends State<GuidanceVideoScreen> {
  late Future<List<Map<String, String>>> _videos;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _videos = _findVideos();
  }

  Future<List<Map<String, String>>> _findVideos() async {
    final preferences = await SharedPreferences.getInstance();
    final saved =
        preferences.getString('tutorial_${widget.exerciseName.toLowerCase()}');
    Map<String, String>? selected;
    try {
      if (saved != null)
        selected = Map<String, String>.from(jsonDecode(saved) as Map);
    } catch (_) {}
    try {
      final results =
          await YouTubeService().fetchRecommendedVideos(widget.exerciseName);
      if (selected != null)
        return [
          selected,
          ...results.where((video) => video['videoId'] != selected!['videoId'])
        ];
      return results;
    } catch (_) {
      if (selected != null) return [selected];
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${widget.exerciseName} videos')),
        body: SafeArea(
            child: Column(children: [
          const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Select a tutorial to watch inside NeuroFit.',
              )),
          Expanded(
              child: FutureBuilder<List<Map<String, String>>>(
            future: _videos,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final videos = snapshot.data ?? [];
              if (videos.isEmpty)
                return Center(
                    child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                          snapshot.hasError
                              ? snapshot.error
                                  .toString()
                                  .replaceFirst('Exception: ', '')
                              : 'No tutorials were found.',
                          textAlign: TextAlign.center),
                    ),
                    TextButton(
                        onPressed: () => setState(_load),
                        child: const Text('Retry')),
                  ],
                ));
              return ListView.builder(
                  itemCount: videos.length,
                  itemBuilder: (context, index) {
                    final video = videos[index];
                    return Card(
                        margin: const EdgeInsets.all(12),
                        child: InkWell(
                          onTap: () async {
                            final preferences =
                                await SharedPreferences.getInstance();
                            await preferences.setString(
                                'tutorial_${widget.exerciseName.toLowerCase()}',
                                jsonEncode(video));
                            if (!context.mounted) return;
                            await Navigator.of(context)
                                .push(MaterialPageRoute<void>(
                              builder: (_) => YoutubeTutorialPlayer(
                                  videoId: video['videoId']!,
                                  title: video['title']!),
                            ));
                          },
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if ((video['thumbnail'] ?? '').isNotEmpty)
                                    AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: Image.network(video['thumbnail']!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(Icons.play_circle)),
                                    ),
                                  const SizedBox(height: 8),
                                  Text(video['title']!,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Text(video['channel'] ?? 'Unknown channel'),
                                  const Text('Watch in NeuroFit ▶'),
                                ],
                              )),
                        ));
                  });
            },
          )),
        ])),
      );
}
