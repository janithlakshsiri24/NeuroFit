import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/youtube_service.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/design_system_components.dart';
import 'youtube_tutorial_player.dart';

class GuidanceVideoScreen extends StatefulWidget {
  final String exerciseName;
  const GuidanceVideoScreen({super.key, required this.exerciseName});

  @override
  State<GuidanceVideoScreen> createState() => _GuidanceVideoScreenState();
}

class _GuidanceVideoScreenState extends State<GuidanceVideoScreen> {
  late Future<YouTubeGuidanceResult> _guidance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load({bool forceRefresh = false}) =>
      _guidance = _findGuidance(forceRefresh: forceRefresh);

  Future<YouTubeGuidanceResult> _findGuidance(
      {bool forceRefresh = false}) async {
    final preferences = await SharedPreferences.getInstance();
    final saved =
        preferences.getString('tutorial_${widget.exerciseName.toLowerCase()}');
    Map<String, String>? selected;
    try {
      if (saved != null) {
        selected = Map<String, String>.from(jsonDecode(saved) as Map);
      }
    } catch (_) {
      // Ignore a stale or malformed cached selection and reload from the API.
    }

    final result = await YouTubeService().fetchGuidance(widget.exerciseName,
        forceRefresh: forceRefresh);
    if (selected == null ||
        result.videos
            .any((video) => video['videoId'] == selected!['videoId'])) {
      return result;
    }
    return YouTubeGuidanceResult(
      videos: [selected, ...result.videos],
      searchUrl: result.searchUrl,
      message: result.message,
    );
  }

  Future<void> _openSearch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'www.youtube.com' ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Could not open YouTube. Check that a browser is installed.')));
    }
  }

  Future<void> _play(Map<String, String> video) async {
    final videoId = video['videoId'];
    if (videoId == null || videoId.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
        'tutorial_${widget.exerciseName.toLowerCase()}', jsonEncode(video));
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => YoutubeTutorialPlayer(
          videoId: videoId, title: video['title'] ?? 'Exercise tutorial'),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NeuroFitUiTokens.bg,
        appBar: AppBar(
          title: Text('${widget.exerciseName} videos'),
          backgroundColor: NeuroFitUiTokens.bg,
          actions: [
            IconButton(
              tooltip: 'Refresh tutorials',
              onPressed: () => setState(() => _load(forceRefresh: true)),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child:
                    Text('Choose an exercise tutorial to watch in NeuroFit.'),
              ),
            ),
            Expanded(
              child: FutureBuilder<YouTubeGuidanceResult>(
                future: _guidance,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: 3,
                      itemBuilder: (_, __) => const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: UiSkeletonBlock(
                            width: double.infinity, height: 132),
                      ),
                    );
                  }

                  final result = snapshot.data;
                  if (snapshot.hasError || result == null) {
                    return _FallbackState(
                      message:
                          'Could not load in-app tutorials. You can retry or search YouTube directly.',
                      searchUrl: _searchUrl,
                      onRetry: () => setState(_load),
                      onSearch: _openSearch,
                    );
                  }

                  if (result.videos.isEmpty) {
                    return _FallbackState(
                      message: result.message ??
                          'No in-app tutorials are available right now. You can search YouTube directly.',
                      searchUrl: result.searchUrl,
                      onRetry: () => setState(_load),
                      onSearch: _openSearch,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount:
                        result.videos.length + (result.message == null ? 0 : 1),
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: NeuroFitUiSpace.s3),
                    itemBuilder: (context, index) {
                      if (result.message != null && index == 0) {
                        return _CachedNotice(message: result.message!);
                      }
                      final videoIndex =
                          index - (result.message == null ? 0 : 1);
                      return _VideoCard(
                        video: result.videos[videoIndex],
                        onTap: () => _play(result.videos[videoIndex]),
                      );
                    },
                  );
                },
              ),
            ),
          ]),
        ),
      );

  String get _searchUrl => Uri.https('www.youtube.com', '/results', {
        'search_query': '${widget.exerciseName} exercise proper form tutorial',
      }).toString();
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, required this.onTap});
  final Map<String, String> video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => UiSurfaceCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: (video['thumbnail'] ?? '').isNotEmpty
                  ? Image.network(video['thumbnail']!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _ThumbnailFallback())
                  : const _ThumbnailFallback(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.play_circle_fill_rounded,
                  color: NeuroFitUiTokens.accent, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(video['title'] ?? 'Exercise tutorial',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(video['channel'] ?? 'YouTube',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: NeuroFitUiTokens.inkMuted)),
                    ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ]),
      );
}

class _ThumbnailFallback extends StatelessWidget {
  const _ThumbnailFallback();
  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: NeuroFitUiTokens.surfaceDark,
        child: Center(
            child: Icon(Icons.play_circle_outline_rounded,
                color: NeuroFitUiTokens.accent, size: 56)),
      );
}

class _CachedNotice extends StatelessWidget {
  const _CachedNotice({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => UiSurfaceCard(
        child: Row(children: [
          const Icon(Icons.info_outline, color: NeuroFitUiTokens.accentText),
          const SizedBox(width: 12),
          Expanded(child: Text('$message Showing your saved tutorial.')),
        ]),
      );
}

class _FallbackState extends StatelessWidget {
  const _FallbackState({
    required this.message,
    required this.searchUrl,
    required this.onRetry,
    required this.onSearch,
  });
  final String message;
  final String searchUrl;
  final VoidCallback onRetry;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: UiSurfaceCard(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.ondemand_video_rounded,
                  size: 44, color: NeuroFitUiTokens.accent),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry')),
                FilledButton.icon(
                    onPressed: () => onSearch(searchUrl),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Open in YouTube')),
              ]),
            ]),
          ),
        ),
      );
}
