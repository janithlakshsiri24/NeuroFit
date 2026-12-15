import 'dart:async';
import 'package:flutter/material.dart';

class ExerciseTimer extends StatefulWidget {
  final int seconds;
  final bool autoStart;
  final VoidCallback onComplete;

  const ExerciseTimer({
    super.key,
    required this.seconds,
    this.autoStart = false,
    required this.onComplete,
  });

  @override
  State<ExerciseTimer> createState() => _ExerciseTimerState();
}

class _ExerciseTimerState extends State<ExerciseTimer>
    with WidgetsBindingObserver {
  late int _remaining;
  Timer? _timer;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _remaining = widget.seconds;
    if (widget.autoStart) _toggleTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _isRunning) {
      _timer?.cancel();
      if (mounted) setState(() => _isRunning = false);
    }
  }

  void _toggleTimer() {
    if (_remaining <= 0) return;
    if (_isRunning) {
      _timer?.cancel();
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true) {
          _timer?.cancel();
          setState(() => _isRunning = false);
          return;
        }
        setState(() {
          _remaining--;
          if (_remaining == 0) _isRunning = false;
        });
        if (_remaining == 0) {
          _timer?.cancel();
          widget.onComplete();
        }
      });
    }
    setState(() => _isRunning = !_isRunning);
  }

  String get _formattedTime {
    final min = (_remaining ~/ 60).toString().padLeft(2, '0');
    final sec = (_remaining % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formattedTime,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
              onPressed: _toggleTimer,
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                _timer?.cancel();
                setState(() {
                  _remaining = widget.seconds;
                  _isRunning = false;
                });
              },
            ),
          ],
        ),
      ],
    );
  }
}
