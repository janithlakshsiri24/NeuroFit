import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../providers/workout_provider.dart';
import '../services/privacy_service.dart';
import '../theme/neurofit_theme.dart';
import '../widgets/bento_card.dart';
import '../widgets/wellness_disclaimer.dart';

class ReadinessHubScreen extends StatefulWidget {
  const ReadinessHubScreen({super.key, this.onStartWorkout});
  final VoidCallback? onStartWorkout;

  @override
  State<ReadinessHubScreen> createState() => _ReadinessHubScreenState();
}

class _ReadinessHubScreenState extends State<ReadinessHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final health = context.read<HealthProvider>();
    final userId = context.read<AuthProvider>().user?.id;
    if (userId != null) await PrivacyService().loadHealthConsent(userId);
    await health.initialize(userId: userId);
    if (!mounted) return;
    await health.fetchBiometricHistory(
      startDate: DateTime.now().subtract(const Duration(days: 7)),
      endDate: DateTime.now(),
    );
    if (!mounted) return;
    final score = health.readinessScore;
    if (score != null)
      await context.read<WorkoutProvider>().fetchDailyWorkout(score);
  }

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final auth = context.watch<AuthProvider>();
    final workout = context.watch<WorkoutProvider>();
    final score = health.readinessScore;
    final synced =
        health.isConnected && score?.score != null && !auth.isDemoMode;
    final title = score == null || score.score == null
        ? 'Health data unavailable'
        : score.score! >= 80
            ? 'Ready for High Strain'
            : score.score! >= 60
                ? 'Ready for Moderate Training'
                : 'Prioritize Recovery';
    final hrv = health.hrvSeries
        .where((e) => e.hrv != null)
        .map((e) => e.hrv!)
        .toList();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
            children: [
              Row(children: [
                const Expanded(
                    child: Text('Today',
                        style: TextStyle(
                            fontSize: 30, fontWeight: FontWeight.w700))),
                IconButton(
                  tooltip: 'Profile',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.profile),
                  icon: const Icon(Icons.person_outline,
                      color: NeuroFitTokens.textPrimary),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                synced ? 'HEALTH CONNECT SYNCED' : 'OFFLINE / LOCAL MODE',
                style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: NeuroFitTokens.cyan),
              ),
              const SizedBox(height: 16),
              const WellnessDisclaimer(),
              BentoCard(
                glowColor: NeuroFitTokens.cyan,
                child: SizedBox(
                  height: 286,
                  child: Column(children: [
                    const Align(
                        alignment: Alignment.centerLeft,
                        child: _Label('NEURO READINESS')),
                    Expanded(
                      child: Center(
                        child: SizedBox(
                          width: 160,
                          height: 160,
                          child: CustomPaint(
                            painter: ReadinessArcPainter(score?.score),
                            child: Center(
                                child: Text(
                                    score?.score == null
                                        ? '—'
                                        : '${score!.score}',
                                    style: const TextStyle(
                                        fontSize: 52,
                                        fontWeight: FontWeight.w300,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ]))),
                          ),
                        ),
                      ),
                    ),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(score?.recommendation ?? health.connectionStatus,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: NeuroFitTokens.textSecondary, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(
                        'Used: ${_signalNames(score?.signalsUsed ?? const [])}\nMissing: ${_signalNames(score?.signalsMissing ?? const [
                              'hrv',
                              'sleep',
                              'stress',
                              'resting_hr'
                            ])}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: NeuroFitTokens.textSecondary, fontSize: 10)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(builder: (context, constraints) {
                final width = (constraints.maxWidth - 12) / 2;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  SizedBox(
                      width: width,
                      child: _MetricTile(
                          label: 'HRV',
                          value: score?.hrv == null
                              ? '—'
                              : score!.hrv!.toStringAsFixed(0),
                          unit: 'ms',
                          footer:
                              hrv.length < 2 ? 'More readings for trend' : null,
                          chart: hrv.length < 2
                              ? null
                              : CustomPaint(
                                  size: const Size(double.infinity, 28),
                                  painter: HrvSparklinePainter(hrv)))),
                  SizedBox(
                      width: width,
                      child: _MetricTile(
                          label: 'RESTING HR',
                          value: score?.restingHr == null
                              ? '—'
                              : '${score!.restingHr}',
                          unit: 'bpm',
                          footer: 'Daily baseline')),
                  SizedBox(
                      width: width,
                      child: _MetricTile(
                          label: 'SLEEP',
                          value: score?.sleepHours == null
                              ? '—'
                              : score!.sleepHours!.toStringAsFixed(1),
                          unit: 'hrs',
                          footer: 'Sleep stages unavailable',
                          chart: CustomPaint(
                              size: const Size(double.infinity, 12),
                              painter:
                                  SleepDurationPainter(score?.sleepHours)))),
                ]);
              }),
              const SizedBox(height: 12),
              BentoCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('ADAPTIVE SESSION'),
                      const SizedBox(height: 10),
                      Text(
                          workout.todaysWorkout?.name ??
                              'Choose your next session',
                          style: const TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(
                          workout.todaysWorkout?.description ??
                              'A plan appears when readiness data is available.',
                          style: const TextStyle(
                              color: NeuroFitTokens.textSecondary)),
                      const SizedBox(height: 16),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: widget.onStartWorkout ??
                                () => Navigator.pushNamed(
                                    context, AppRoutes.training),
                            child: const Text('Start Adaptive Workout'),
                          )),
                    ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _signalNames(List<String> signals) {
  if (signals.isEmpty) return 'none';
  const labels = {
    'hrv': 'HRV',
    'sleep': 'Sleep',
    'stress': 'Stress',
    'resting_hr': 'Resting HR',
  };
  return signals.map((signal) => labels[signal] ?? signal).join(', ');
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: NeuroFitTokens.textSecondary,
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700));
}

class _MetricTile extends StatelessWidget {
  const _MetricTile(
      {required this.label,
      required this.value,
      required this.unit,
      this.footer,
      this.chart});
  final String label, value, unit;
  final String? footer;
  final Widget? chart;
  @override
  Widget build(BuildContext context) => BentoCard(
      child: SizedBox(
          height: 116,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Label(label),
            const SizedBox(height: 11),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w500,
                      fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: 5),
              Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(unit,
                      style: const TextStyle(
                          color: NeuroFitTokens.textSecondary, fontSize: 12))),
            ]),
            const Spacer(),
            if (chart != null)
              SizedBox(height: 16, width: double.infinity, child: chart!)
            else
              Text(footer ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: NeuroFitTokens.textSecondary, fontSize: 10)),
          ])));
}

class ReadinessArcPainter extends CustomPainter {
  const ReadinessArcPainter(this.score);
  final int? score;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(12, 12, size.width - 24, size.height - 24);
    const start = math.pi * .75;
    const sweep = math.pi * 1.5;
    canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = NeuroFitTokens.elevated
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round);
    if (score == null) return;
    canvas.drawArc(
        rect,
        start,
        sweep * (score!.clamp(0, 100) / 100),
        false,
        Paint()
          ..shader = NeuroFitTokens.dataGradient.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant ReadinessArcPainter oldDelegate) =>
      oldDelegate.score != score;
}

class HrvSparklinePainter extends CustomPainter {
  const HrvSparklinePainter(this.values);
  final List<double> values;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final range = math.max(1.0, high - low);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y = size.height - 2 - (values[i] - low) / range * (size.height - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = NeuroFitTokens.cyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant HrvSparklinePainter oldDelegate) =>
      oldDelegate.values != values;
}

class SleepDurationPainter extends CustomPainter {
  const SleepDurationPainter(this.hours);
  final double? hours;
  @override
  void paint(Canvas canvas, Size size) {
    final r =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.drawRRect(r, Paint()..color = NeuroFitTokens.elevated);
    if (hours == null) return;
    final fill =
        Rect.fromLTWH(0, 0, size.width * (hours!.clamp(0, 8) / 8), size.height);
    canvas.drawRRect(
        RRect.fromRectAndRadius(fill, const Radius.circular(6)),
        Paint()
          ..shader =
              NeuroFitTokens.dataGradient.createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(covariant SleepDurationPainter oldDelegate) =>
      oldDelegate.hours != hours;
}
