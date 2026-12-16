import 'dart:math';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import 'training_store.dart';

class ProgressionChartView extends StatefulWidget {
  final TrainingStore store;
  const ProgressionChartView({super.key, required this.store});

  @override
  State<ProgressionChartView> createState() => _ProgressionChartViewState();
}

enum _ChartMode { strength, volume, weight }

class _ProgressionChartViewState extends State<ProgressionChartView> {
  _ChartMode _mode = _ChartMode.strength;
  String? _selectedExerciseId;
  int? _selectedPointIndex;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final sessions = store
        .rows('session')
        .where((s) =>
            s['abandoned'] != true &&
            (s['finished'] == true || store.sets(s).isNotEmpty))
        .toList()
      ..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));

    final exercisesWithSets = sessions
        .expand(store.sets)
        .map((s) => s['exerciseId'] as String)
        .toSet()
        .toList();

    if (_selectedExerciseId == null && exercisesWithSets.isNotEmpty) {
      _selectedExerciseId = exercisesWithSets.first;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NF.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: NF.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart, color: NF.accent, size: 22),
              const SizedBox(width: 8),
              const Text(
                'Performance Trends',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: NF.textPrimary,
                ),
              ),
              const Spacer(),
              _buildModeSelector(),
            ],
          ),
          const SizedBox(height: 12),
          if (_mode == _ChartMode.strength)
            _buildExerciseSelector(exercisesWithSets, store),
          const SizedBox(height: 10),
          _buildChartBody(sessions, store),
        ],
      ),
    );
  }

  Widget _buildModeSelector() {
    return SegmentedButton<_ChartMode>(
      segments: const [
        ButtonSegment(
          value: _ChartMode.strength,
          label: Text('e1RM', style: TextStyle(fontSize: 11)),
        ),
        ButtonSegment(
          value: _ChartMode.volume,
          label: Text('Volume', style: TextStyle(fontSize: 11)),
        ),
        ButtonSegment(
          value: _ChartMode.weight,
          label: Text('Weight', style: TextStyle(fontSize: 11)),
        ),
      ],
      selected: {_mode},
      onSelectionChanged: (set) {
        setState(() {
          _mode = set.first;
          _selectedPointIndex = null;
        });
      },
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return NF.accent.withValues(alpha: 0.2);
          }
          return NF.surface2;
        }),
      ),
    );
  }

  Widget _buildExerciseSelector(List<String> exerciseIds, TrainingStore store) {
    if (exerciseIds.isEmpty) {
      return const SizedBox.shrink();
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: exerciseIds.map((id) {
          final isSelected = id == _selectedExerciseId;
          final name = store.exercise(id)?['name'] ?? id;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                name,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? NF.bg : NF.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              selectedColor: NF.accent,
              backgroundColor: NF.surface2,
              onSelected: (val) {
                if (val) {
                  setState(() {
                    _selectedExerciseId = id;
                    _selectedPointIndex = null;
                  });
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChartBody(
      List<Map<String, dynamic>> sessions, TrainingStore store) {
    final List<_ChartPoint> points = [];
    double? targetLine;
    String unit = 'kg';

    if (_mode == _ChartMode.strength) {
      unit = 'kg';
      if (_selectedExerciseId != null) {
        for (final session in sessions) {
          final matchingSets = store
              .sets(session)
              .where((s) =>
                  s['exerciseId'] == _selectedExerciseId &&
                  s['type'] != 'warmup')
              .toList();
          if (matchingSets.isNotEmpty) {
            double bestE1RM = 0;
            for (final s in matchingSets) {
              final est = store.estimatedMax(s);
              if (est > bestE1RM) bestE1RM = est;
            }
            if (bestE1RM > 0) {
              final dateStr = '${session['date']}'.split('T').first;
              points.add(_ChartPoint(date: dateStr, value: bestE1RM));
            }
          }
        }
      }
    } else if (_mode == _ChartMode.volume) {
      unit = 'kg';
      for (final session in sessions) {
        final sets = store.sets(session);
        double sessionVolume = 0;
        for (final s in sets) {
          final w = (s['weight'] as num?)?.toDouble() ?? 0;
          final r = (s['reps'] as num?)?.toInt() ?? 0;
          if (w > 0 && r > 0) {
            sessionVolume += (w * r);
          }
        }
        if (sessionVolume > 0) {
          final dateStr = '${session['date']}'.split('T').first;
          points.add(_ChartPoint(date: dateStr, value: sessionVolume));
        }
      }
    } else if (_mode == _ChartMode.weight) {
      unit = 'kg';
      final goalKg = store.entity('weight-goal')?['kg'];
      if (goalKg is num) {
        targetLine = goalKg.toDouble();
      }
      final weights = store.rows('weight')
        ..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
      for (final w in weights) {
        final kg = (w['kg'] as num?)?.toDouble();
        if (kg != null && kg > 0) {
          points.add(_ChartPoint(date: '${w['date']}', value: kg));
        }
      }
    }

    if (points.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.query_stats,
                size: 40, color: NF.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 8),
            Text(
              _mode == _ChartMode.strength
                  ? 'No sets recorded for this exercise yet'
                  : _mode == _ChartMode.volume
                      ? 'Complete a workout session to see volume trends'
                      : 'Log bodyweight weigh-ins to plot your weight curve',
              style: const TextStyle(color: NF.textMuted, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final values = points.map((p) => p.value).toList();
    final maxValue = values.reduce(max);
    final avgValue = values.reduce((a, b) => a + b) / values.length;
    final latestValue = values.last;

    return Column(
      children: [
        // KPI Summary stats bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: NF.surface2,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _metricPill('Latest', '${latestValue.toStringAsFixed(1)} $unit'),
              _metricPill('Best', '${maxValue.toStringAsFixed(1)} $unit'),
              _metricPill('Avg', '${avgValue.toStringAsFixed(1)} $unit'),
              if (targetLine != null)
                _metricPill('Goal', '${targetLine.toStringAsFixed(1)} $unit'),
            ],
          ),
        ),
        // Interactive Canvas Chart
        SizedBox(
          height: 180,
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              return GestureDetector(
                onTapUp: (details) {
                  final width = constraints.maxWidth;
                  if (points.length <= 1) return;
                  final step = (width - 40) / (points.length - 1);
                  final touchX =
                      (details.localPosition.dx - 20).clamp(0.0, width - 40);
                  final idx =
                      (touchX / step).round().clamp(0, points.length - 1);
                  setState(() => _selectedPointIndex = idx);
                },
                child: CustomPaint(
                  size: Size(constraints.maxWidth, 180),
                  painter: _ChartPainter(
                    points: points,
                    targetLine: targetLine,
                    unit: unit,
                    selectedIndex: _selectedPointIndex,
                  ),
                ),
              );
            },
          ),
        ),
        if (_selectedPointIndex != null &&
            _selectedPointIndex! < points.length) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: NF.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: NF.accent.withValues(alpha: 0.4)),
            ),
            child: Text(
              '${points[_selectedPointIndex!].date}: ${points[_selectedPointIndex!].value.toStringAsFixed(1)} $unit',
              style: const TextStyle(
                color: NF.accent,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _metricPill(String label, String value) {
    return Column(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
              fontSize: 10, color: NF.textMuted, letterSpacing: 0.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: NF.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ChartPoint {
  final String date;
  final double value;
  _ChartPoint({required this.date, required this.value});
}

class _ChartPainter extends CustomPainter {
  final List<_ChartPoint> points;
  final double? targetLine;
  final String unit;
  final int? selectedIndex;

  _ChartPainter({
    required this.points,
    this.targetLine,
    required this.unit,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const padLeft = 32.0;
    const padRight = 16.0;
    const padTop = 16.0;
    const padBottom = 28.0;

    final chartW = size.width - padLeft - padRight;
    final chartH = size.height - padTop - padBottom;

    final values = points.map((p) => p.value).toList();
    if (targetLine != null) values.add(targetLine!);

    double minV = values.reduce(min);
    double maxV = values.reduce(max);
    if (minV == maxV) {
      minV = max(0, minV - 10);
      maxV += 10;
    } else {
      final buffer = (maxV - minV) * 0.15;
      minV = max(0, minV - buffer);
      maxV += buffer;
    }

    final gridPaint = Paint()
      ..color = NF.border.withValues(alpha: 0.6)
      ..strokeWidth = 1.0;

    const textStyle = TextStyle(color: NF.textMuted, fontSize: 10);

    // 3 Grid horizontal lines with value labels
    for (var i = 0; i <= 2; i++) {
      final y = padTop + chartH * (i / 2);
      canvas.drawLine(
          Offset(padLeft, y), Offset(size.width - padRight, y), gridPaint);
      final val = maxV - (i / 2) * (maxV - minV);
      final textSpan = TextSpan(text: val.toInt().toString(), style: textStyle);
      final tp = TextPainter(text: textSpan, textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(padLeft - tp.width - 6, y - tp.height / 2));
    }

    // Optional Target Goal Line
    if (targetLine != null && targetLine! >= minV && targetLine! <= maxV) {
      final goalY =
          padTop + chartH * (1 - (targetLine! - minV) / (maxV - minV));
      final goalPaint = Paint()
        ..color = NF.coral.withValues(alpha: 0.8)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      // Dashed line
      const dashW = 6.0;
      const spaceW = 4.0;
      double curX = padLeft;
      while (curX < size.width - padRight) {
        canvas.drawLine(
          Offset(curX, goalY),
          Offset(min(curX + dashW, size.width - padRight), goalY),
          goalPaint,
        );
        curX += dashW + spaceW;
      }
    }

    // Calculate canvas coordinates for points
    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? padLeft + chartW / 2
          : padLeft + (chartW / (points.length - 1)) * i;
      final y =
          padTop + chartH * (1 - (points[i].value - minV) / (maxV - minV));
      offsets.add(Offset(x, y));
    }

    // Gradient fill beneath line
    if (offsets.length > 1) {
      final fillPath = Path()..moveTo(offsets.first.dx, padTop + chartH);
      for (final pt in offsets) {
        fillPath.lineTo(pt.dx, pt.dy);
      }
      fillPath.lineTo(offsets.last.dx, padTop + chartH);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            NF.accent.withValues(alpha: 0.35),
            NF.accent.withValues(alpha: 0.0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(padLeft, padTop, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);
    }

    // Line stroke
    final linePaint = Paint()
      ..color = NF.accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    canvas.drawPath(linePath, linePaint);

    // Draw dots and date labels on X axis
    final dotPaint = Paint()..color = NF.accent;
    final dotBorderPaint = Paint()
      ..color = NF.surface
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < offsets.length; i++) {
      final isSel = selectedIndex == i;
      final radius = isSel ? 6.0 : 3.5;

      canvas.drawCircle(offsets[i], radius, dotPaint);
      canvas.drawCircle(offsets[i], radius, dotBorderPaint);

      // Date labels on bottom for first, middle, last
      if (offsets.length <= 4 ||
          i == 0 ||
          i == offsets.length - 1 ||
          (offsets.length > 4 && i == offsets.length ~/ 2)) {
        final dateLabel = points[i].date.length >= 5
            ? points[i].date.substring(5)
            : points[i].date;
        final span = TextSpan(text: dateLabel, style: textStyle);
        final tp = TextPainter(text: span, textDirection: TextDirection.ltr)
          ..layout();
        tp.paint(
            canvas, Offset(offsets[i].dx - tp.width / 2, padTop + chartH + 6));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.targetLine != targetLine ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
