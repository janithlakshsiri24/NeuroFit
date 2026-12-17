import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/youtube_service.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/design_system_components.dart';
import 'youtube_tutorial_player.dart';

/// Resolves one exercise-specific assignment and opens it in the embedded
/// player automatically. The saved selection is reused on later visits.
class GuidanceVideoScreen extends StatefulWidget {
  final String exerciseName;
  const GuidanceVideoScreen({super.key, required this.exerciseName});

  @override
  State<GuidanceVideoScreen> createState() => _GuidanceVideoScreenState();
}

class _GuidanceVideoScreenState extends State<GuidanceVideoScreen> {
  bool _loading = true;
  bool _playerOpened = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAndPlay();
  }

  Future<void> _loadAndPlay({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      final assignmentKey =
          'tutorial_${widget.exerciseName.trim().toLowerCase()}';
      final saved = _readSavedVideo(preferences.getString(assignmentKey));
      final result = await YouTubeService()
          .fetchGuidance(widget.exerciseName, forceRefresh: forceRefresh);
      if (result.videos.isEmpty) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _errorMessage = result.message ??
              'No embedded tutorial is available. Check your connection and retry.';
        });
        return;
      }

      final savedId = saved?['videoId'];
      final savedIndex = savedId == null
          ? -1
          : result.videos.indexWhere((item) => item['videoId'] == savedId);
      final video =
          savedIndex >= 0 ? result.videos[savedIndex] : result.videos.first;
      final videoId = video['videoId'];
      if (videoId == null || videoId.isEmpty) {
        throw StateError(
            'The selected tutorial does not have a playable video.');
      }

      await preferences.setString(assignmentKey, jsonEncode(video));
      if (!mounted) return;

      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => YoutubeTutorialPlayer(
          videoId: videoId,
          title: video['title'] ?? '${widget.exerciseName} tutorial',
        ),
      ));
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playerOpened = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage =
            'No embedded ${widget.exerciseName} tutorial is available right now. Check your connection and retry.';
      });
    }
  }

  Map<String, String>? _readSavedVideo(String? raw) {
    if (raw == null) return null;
    try {
      final video = Map<String, String>.from(jsonDecode(raw) as Map);
      return (video['videoId'] ?? '').isEmpty ? null : video;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NeuroFitUiTokens.bg,
        appBar: AppBar(
          title: Text('${widget.exerciseName} video'),
          backgroundColor: NeuroFitUiTokens.bg,
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: UiSurfaceCard(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    _loading
                        ? Icons.ondemand_video_rounded
                        : _playerOpened
                            ? Icons.check_circle_outline_rounded
                            : Icons.video_library_outlined,
                    size: 44,
                    color: NeuroFitUiTokens.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _loading
                        ? 'Opening your ${widget.exerciseName} video…'
                        : _playerOpened
                            ? 'Your tutorial was closed.'
                            : _errorMessage ?? 'The tutorial is unavailable.',
                    textAlign: TextAlign.center,
                  ),
                  if (_loading) ...[
                    const SizedBox(height: 20),
                    const CircularProgressIndicator(
                        color: NeuroFitUiTokens.accent),
                  ] else ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () =>
                          _loadAndPlay(forceRefresh: !_playerOpened),
                      icon: Icon(_playerOpened
                          ? Icons.replay_rounded
                          : Icons.refresh_rounded),
                      label: Text(_playerOpened ? 'Play again' : 'Retry'),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );
}
