import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

class YoutubeTutorialPlayer extends StatefulWidget {
  final String videoId;
  final String title;
  const YoutubeTutorialPlayer(
      {super.key, required this.videoId, required this.title});
  @override
  State<YoutubeTutorialPlayer> createState() => _YoutubeTutorialPlayerState();
}

class _YoutubeTutorialPlayerState extends State<YoutubeTutorialPlayer>
    with WidgetsBindingObserver {
  static const _native = MethodChannel('neurofit/video');
  late final YoutubePlayerController _controller;
  bool _pipSupported = false, _pip = false, _muted = false;
  double _volume = 100;
  List<double> _rates = [1];
  double _rate = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: false,
      params: const YoutubePlayerParams(
          showControls: true, showFullscreenButton: true, playsInline: true),
    );
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _native.setMethodCallHandler((call) async {
        if (call.method == 'pipChanged' && mounted) {
          setState(() => _pip = call.arguments == true);
          if (!_pip &&
              WidgetsBinding.instance.lifecycleState !=
                  AppLifecycleState.resumed) {
            await _controller.pauseVideo();
          }
        }
      });
      _native.invokeMethod<bool>('pipSupported').then((supported) {
        if (mounted) setState(() => _pipSupported = supported == true);
      }).catchError((_) {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_pip && state != AppLifecycleState.resumed) _controller.pauseVideo();
  }

  Future<void> _skip(double offset) async {
    final position = await _controller.currentTime;
    final duration = await _controller.duration;
    await _controller.seekTo(
        seconds: (position + offset).clamp(0, duration).toDouble(),
        allowSeekAhead: true);
  }

  Future<void> _enterPip() async {
    setState(() => _pip = true);
    await WidgetsBinding.instance.endOfFrame;
    try {
      final entered = await _native.invokeMethod<bool>('enterPip');
      if (mounted && entered != true) {
        setState(() => _pip = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Picture-in-Picture is unavailable on this device.')));
      }
    } catch (_) {
      if (mounted) setState(() => _pip = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
      _native.setMethodCallHandler(null);
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => YoutubePlayerScaffold(
        controller: _controller,
        aspectRatio: 16 / 9,
        builder: (context, player) {
          if (_pip)
            return Scaffold(
                backgroundColor: Colors.black, body: Center(child: player));
          return Scaffold(
            appBar: AppBar(title: const Text('Exercise tutorial'), actions: [
              IconButton(
                  tooltip: 'Open in YouTube',
                  icon: const Icon(Icons.open_in_new_rounded),
                  onPressed: () => launchUrl(
                        Uri.https('www.youtube.com', '/watch', {
                          'v': widget.videoId,
                        }),
                        mode: LaunchMode.externalApplication,
                      )),
              IconButton(
                  tooltip: 'Close video',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _controller.pauseVideo();
                    Navigator.pop(context);
                  }),
            ]),
            body: SafeArea(
                child: ListView(children: [
              player,
              Padding(
                  padding: const EdgeInsets.all(16), child: Text(widget.title)),
              YoutubeValueBuilder(
                  controller: _controller,
                  builder: (context, value) {
                    if (value.hasError)
                      return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'YouTube cannot play this video here. It may be removed, restricted, or unavailable for embedding. Close and select another tutorial.',
                          ));
                    return Column(children: [
                      if (!(value.playerState != PlayerState.unknown) ||
                          value.playerState == PlayerState.buffering)
                        const LinearProgressIndicator(),
                      Wrap(alignment: WrapAlignment.center, children: [
                        IconButton(
                            tooltip: 'Rewind 10 seconds',
                            onPressed:
                                (value.playerState != PlayerState.unknown)
                                    ? () => _skip(-10)
                                    : null,
                            icon: const Icon(Icons.replay_10)),
                        IconButton(
                            tooltip: 'Play or pause',
                            onPressed:
                                (value.playerState != PlayerState.unknown)
                                    ? () {
                                        if (value.playerState ==
                                            PlayerState.playing) {
                                          _controller.pauseVideo();
                                        } else {
                                          _controller.playVideo();
                                        }
                                      }
                                    : null,
                            icon: Icon(value.playerState == PlayerState.playing
                                ? Icons.pause
                                : Icons.play_arrow)),
                        IconButton(
                            tooltip: 'Forward 10 seconds',
                            onPressed:
                                (value.playerState != PlayerState.unknown)
                                    ? () => _skip(10)
                                    : null,
                            icon: const Icon(Icons.forward_10)),
                        IconButton(
                            tooltip: _muted ? 'Unmute' : 'Mute',
                            onPressed:
                                (value.playerState != PlayerState.unknown)
                                    ? () {
                                        setState(() => _muted = !_muted);
                                        if (_muted) {
                                          _controller.mute();
                                        } else {
                                          _controller.unMute();
                                        }
                                      }
                                    : null,
                            icon: Icon(
                                _muted ? Icons.volume_off : Icons.volume_up)),
                        if (_pipSupported)
                          IconButton(
                              tooltip: 'Picture-in-Picture',
                              onPressed:
                                  (value.playerState != PlayerState.unknown)
                                      ? _enterPip
                                      : null,
                              icon: const Icon(Icons.picture_in_picture_alt)),
                      ]),
                      Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(children: [
                            const Text('Volume'),
                            Expanded(
                                child: Slider(
                                    value: _volume,
                                    min: 0,
                                    max: 100,
                                    onChanged: (value.playerState !=
                                            PlayerState.unknown)
                                        ? (volume) {
                                            setState(() {
                                              _volume = volume;
                                              _muted = volume == 0;
                                            });
                                            _controller.unMute();
                                            _controller
                                                .setVolume(volume.round());
                                          }
                                        : null)),
                          ])),
                      TextButton(
                          onPressed: (value.playerState != PlayerState.unknown)
                              ? () async {
                                  final rates =
                                      await _controller.availablePlaybackRates;
                                  if (mounted && rates.isNotEmpty)
                                    setState(() => _rates = rates);
                                }
                              : null,
                          child: const Text('Load available playback speeds')),
                      DropdownButton<double>(
                          value: _rate,
                          items: _rates
                              .map((rate) => DropdownMenuItem(
                                    value: rate,
                                    child: Text('${rate}×'),
                                  ))
                              .toList(),
                          onChanged: (value.playerState != PlayerState.unknown)
                              ? (rate) {
                                  if (rate == null) return;
                                  setState(() => _rate = rate);
                                  _controller.setPlaybackRate(rate);
                                }
                              : null),
                    ]);
                  }),
            ])),
          );
        },
      );
}
