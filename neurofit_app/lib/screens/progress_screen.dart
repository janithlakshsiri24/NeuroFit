import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/readiness_score.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../services/workout_session_store.dart';
import '../theme/neurofit_theme.dart';
import '../training/training_store.dart';
import '../widgets/bento_card.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _days = 7;
  List<ReadinessScore> _scores = [];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final userId = TrainingStore.accountIdFor(
        context.read<AuthProvider>().user?.id);
    final training = context.read<TrainingStore>();
    if (!training.ready || training.uid != userId) {
      await training.initialize(userId);
    }
    if (!mounted) return;
    // Runs once per account. It used to re-page the entire remote history and
    // rewrite the legacy rows on every visit to this screen.
    final legacy = WorkoutSessionStore();
    await training.migrateLegacyHistory(
      workouts: () => legacy.historyFor(userId),
      readiness: () => legacy.readinessHistoryFor(userId),
    );
    training.autoSync();
    if (mounted) setState(() => _scores = training.readinessHistory());
  }

  @override
  Widget build(BuildContext context) {
    final liveScores = context.watch<HealthProvider>().readinessHistory;
    final scores = {
      for (final score in [..._scores, ...liveScores])
        score.date.toIso8601String(): score
    }.values.toList();
    final start = DateTime.now().subtract(Duration(days: _days - 1));
    final from = DateTime(start.year, start.month, start.day);
    final training = context.watch<TrainingStore>();
    final localSessions = training.ready
        ? training
            .rows('session')
            .where((row) =>
                row['finished'] == true &&
                _trainingDate(row) != null &&
                !_trainingDate(row)!.isBefore(from))
            .toList()
        : <Map<String, dynamic>>[];
    final formEvents = training.ready
        ? training.formHistory(limit: 8)
        : <Map<String, dynamic>>[];
    return Scaffold(
        body: SafeArea(
            child: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 112),
          children: [
            const Text('Progress',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('READINESS & TRAINING',
                style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: NeuroFitTokens.cyan)),
            const SizedBox(height: 18),
            Row(
                children: [7, 30]
                    .map((days) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                              label: Text('$days days'),
                              selected: _days == days,
                              onSelected: (_) => setState(() => _days = days)),
                        ))
                    .toList()),
            const SizedBox(height: 12),
            BentoCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Readiness vs estimated load',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text(
                      'Load = session minutes × 2, capped at 100. A visual estimate.',
                      style: TextStyle(
                          color: NeuroFitTokens.textSecondary, fontSize: 11)),
                  const SizedBox(height: 16),
                  SizedBox(
                      height: 140,
                      width: double.infinity,
                      child: CustomPaint(
                          painter: _TrendPainter(
                              days: _days,
                              scores: scores,
                              trainingSessions: localSessions,
                              firstDay: from))),
                  const SizedBox(height: 10),
                  const Row(children: [
                    _Legend('Readiness', NeuroFitTokens.cyan),
                    SizedBox(width: 18),
                    _Legend('Estimated load', NeuroFitTokens.lime),
                  ]),
                  if (scores.where((s) => !s.date.isBefore(from)).isEmpty &&
                      localSessions.isEmpty)
                    const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text('No readings or workouts yet.',
                            style: TextStyle(
                                color: NeuroFitTokens.textSecondary))),
                ])),
            const SizedBox(height: 12),
            BentoCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Workout consistency',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  Text('${localSessions.length} sessions in $_days days',
                      style:
                          const TextStyle(color: NeuroFitTokens.textSecondary)),
                  const SizedBox(height: 16),
                  SizedBox(
                      height: 60,
                      width: double.infinity,
                      child: CustomPaint(
                          painter:
                              _ConsistencyPainter(localSessions, _days, from))),
                ])),
            const SizedBox(height: 18),
            const Text('Recent sessions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (localSessions.isEmpty)
              const BentoCard(
                  child: Text('No completed sessions in this period.',
                      style: TextStyle(color: NeuroFitTokens.textSecondary))),
            for (final session in localSessions.take(8))
              Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BentoCard(
                      child: Row(children: [
                    const Icon(Icons.fitness_center_outlined,
                        color: NeuroFitTokens.cyan),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                              '${session['name'] ?? 'Workout'} · ${_trainingDate(session)!.month}/${_trainingDate(session)!.day}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(_trainingActivitySummary(training, session),
                              style: const TextStyle(
                                  color: NeuroFitTokens.textSecondary,
                                  fontSize: 12)),
                        ])),
                  ]))),
            const SizedBox(height: 18),
            const Text('Recent form feedback',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (formEvents.isEmpty)
              const BentoCard(
                  child: Text(
                      'Form corrections will appear here after a camera check.',
                      style: TextStyle(color: NeuroFitTokens.textSecondary))),
            for (final event in formEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${event['exerciseName'] ?? 'Exercise'} · ${event['issue'] ?? 'Form cue'}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${event['correction'] ?? ''}',
                          style: const TextStyle(
                              color: NeuroFitTokens.textSecondary)),
                      const SizedBox(height: 5),
                      Text(_formEventDate(event['recordedAt']),
                          style: const TextStyle(
                              fontSize: 11,
                              color: NeuroFitTokens.textSecondary)),
                    ],
                  ),
                ),
              ),
          ]),
    )));
  }
}

DateTime? _trainingDate(Map<String, dynamic> session) =>
    DateTime.tryParse('${session['date'] ?? ''}');

int _trainingMinutes(Map<String, dynamic> session) {
  final start = _trainingDate(session);
  final end = DateTime.tryParse('${session['finishedAt'] ?? ''}');
  if (start == null || end == null) return 0;
  return math.max(0, end.difference(start).inMinutes);
}

String _trainingActivitySummary(
    TrainingStore store, Map<String, dynamic> session) {
  final setCount = store.sets(session).length;
  if (setCount > 0) return '${_trainingMinutes(session)} min · $setCount sets';
  final snapshot = session['snapshot'];
  final exercises = snapshot is List ? snapshot.length : 0;
  return '${_trainingMinutes(session)} min · $exercises exercises';
}

String _formEventDate(Object? value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return '';
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.month}/${date.day} at $hour:$minute';
}

class _Legend extends StatelessWidget {
  const _Legend(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                color: NeuroFitTokens.textSecondary, fontSize: 11)),
      ]);
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter(
      {required this.days,
      required this.scores,
      required this.trainingSessions,
      required this.firstDay});
  final int days;
  final List<ReadinessScore> scores;
  final List<Map<String, dynamic>> trainingSessions;
  final DateTime firstDay;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = NeuroFitTokens.borderTop
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final readiness = <int, double>{};
    for (final score in scores) {
      final i = DateTime(score.date.year, score.date.month, score.date.day)
          .difference(firstDay)
          .inDays;
      if (i >= 0 && i < days && score.score != null) {
        readiness[i] = score.score!.toDouble();
      }
    }
    final load = <int, double>{};
    for (final session in trainingSessions) {
      final day = _trainingDate(session);
      if (day == null) continue;
      final i =
          DateTime(day.year, day.month, day.day).difference(firstDay).inDays;
      if (i >= 0 && i < days) {
        load[i] = math.min(100, (load[i] ?? 0) + _trainingMinutes(session) * 2);
      }
    }
    void draw(Map<int, double> values, Color color) {
      final entries = values.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      for (var i = 0; i < entries.length; i++) {
        final point = Offset(
            entries[i].key / math.max(1, days - 1) * size.width,
            size.height * (1 - entries[i].value / 100));
        canvas.drawCircle(point, 3, Paint()..color = color);
        if (i > 0 && entries[i].key - entries[i - 1].key == 1) {
          final prior = Offset(
              entries[i - 1].key / math.max(1, days - 1) * size.width,
              size.height * (1 - entries[i - 1].value / 100));
          canvas.drawLine(prior, point, paint);
        }
      }
    }

    draw(readiness, NeuroFitTokens.cyan);
    draw(load, NeuroFitTokens.lime);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.scores != scores ||
      oldDelegate.trainingSessions != trainingSessions;
}

class _ConsistencyPainter extends CustomPainter {
  const _ConsistencyPainter(this.trainingSessions, this.days, this.firstDay);
  final List<Map<String, dynamic>> trainingSessions;
  final int days;
  final DateTime firstDay;
  @override
  void paint(Canvas canvas, Size size) {
    final counts = List<int>.filled(days, 0);
    for (final session in trainingSessions) {
      final day = _trainingDate(session);
      if (day == null) continue;
      final i =
          DateTime(day.year, day.month, day.day).difference(firstDay).inDays;
      if (i >= 0 && i < days) counts[i]++;
    }
    final width = size.width / days;
    for (var i = 0; i < days; i++) {
      final height =
          counts[i] == 0 ? 4.0 : math.min(60.0, 16.0 + counts[i] * 16);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(i * width + 2, size.height - height,
                  math.max(2, width - 4), height),
              const Radius.circular(3)),
          Paint()
            ..color =
                counts[i] == 0 ? NeuroFitTokens.elevated : NeuroFitTokens.cyan);
    }
  }

  @override
  bool shouldRepaint(covariant _ConsistencyPainter oldDelegate) =>
      oldDelegate.trainingSessions != trainingSessions ||
      oldDelegate.days != days;
}
