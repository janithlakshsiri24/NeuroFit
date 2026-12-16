import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/exercise.dart';
import 'widgets/exercise_timer.dart';
import 'widgets/form_guide_overlay.dart';
import 'package:provider/provider.dart';
import '../../providers/workout_provider.dart';
import '../../providers/vision_coach_provider.dart';

class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;
  final List<Exercise>? exercises;
  final int exerciseIndex;
  final int totalExercises;

  const ExerciseDetailScreen({
    super.key,
    required this.exercise,
    this.exercises,
    required this.exerciseIndex,
    required this.totalExercises,
  });

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  late List<Exercise> _sequence;
  late List<int> _rounds;
  int _position = 0;
  bool _resting = false;
  bool _finished = false;
  Exercise get _exercise => _sequence[_position];

  @override
  void initState() {
    super.initState();
    final exercises = widget.exercises ?? [widget.exercise];
    _sequence = [];
    _rounds = [];
    final maxSets =
        exercises.fold<int>(1, (max, ex) => ex.sets > max ? ex.sets : max);
    for (var round = 1; round <= maxSets; round++) {
      for (final exercise in exercises) {
        if (round <= (exercise.sets > 0 ? exercise.sets : 1)) {
          _sequence.add(exercise);
          _rounds.add(round);
        }
      }
    }
  }

  Future<void> _advance() async {
    if (_finished) return;
    if (!_resting) {
      final controller = TextEditingController(text: '${_exercise.reps}');
      final reps = await showDialog<int>(
          context: context,
          builder: (dialog) => AlertDialog(
                  title: Text('Log ${_exercise.name} set'),
                  content: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Reps completed')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(
                            dialog, int.tryParse(controller.text)),
                        child: const Text('Save set')),
                  ]));
      controller.dispose();
      if (!mounted || reps == null || reps < 0) return;
      context.read<WorkoutProvider>().recordCompletedSet(_exercise.id, reps);
    }
    setState(() {
      if (_resting) {
        _position++;
        _resting = false;
      } else if (_position + 1 < _sequence.length) {
        _resting = true;
      } else {
        _finished = true;
      }
    });
  }

  bool _showFormGuide = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NF.bg,
      appBar: AppBar(
        title: Text(_finished
            ? 'WORKOUT COMPLETE'
            : 'SET ${_rounds[_position]} · EXERCISE ${(widget.exercises ?? [
                  widget.exercise
                ]).indexOf(_exercise) + 1} OF ${widget.exercises?.length ?? 1}'),
        backgroundColor: NF.bg,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
                _showFormGuide
                    ? Icons.remove_red_eye_rounded
                    : Icons.visibility_off_rounded,
                color: NF.accent),
            onPressed: () => setState(() => _showFormGuide = !_showFormGuide),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _exercise.name,
                    style: const TextStyle(
                        color: NF.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _exercise.description,
                    style: const TextStyle(
                        color: NF.textSecondary, fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildInfoBadge(Icons.fitness_center_rounded,
                          _exercise.muscleGroup, NF.accent),
                      const SizedBox(width: 8),
                      _buildInfoBadge(Icons.speed_rounded,
                          _exercise.difficulty.toUpperCase(), NF.info),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: NF.surface,
                      borderRadius: BorderRadius.circular(NF.radiusMd),
                      border: Border.all(color: NF.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStat('SETS', '${_exercise.sets}'),
                        _divider(),
                        _buildStat('REPS', '${_exercise.reps}'),
                        _divider(),
                        _buildStat('TIME', '${_exercise.durationSeconds}s'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Center(
                      child: _finished
                          ? const Text('Workout complete!',
                              style: TextStyle(
                                  color: NF.accent,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold))
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                    _resting
                                        ? 'REST · NEXT: ${_sequence[_position + 1].name}'
                                        : 'EXERCISE · SET ${_rounds[_position]}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: NF.accent)),
                                const SizedBox(height: 16),
                                ExerciseTimer(
                                  key: ValueKey('$_position-$_resting'),
                                  seconds:
                                      _resting ? 10 : _exercise.durationSeconds,
                                  autoStart: true,
                                  onComplete: () {
                                    if (_resting) _advance();
                                  },
                                ),
                              ],
                            ),
                    ),
                  ),
                  if (_showFormGuide)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: FormGuideOverlay(
                        exercise: _exercise,
                        correction:
                            context.watch<VisionCoachProvider>().lastCorrection,
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _finished
                          ? () => Navigator.pop(context, true)
                          : _advance,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NF.action,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(NF.radiusMd)),
                      ),
                      child: Text(
                        _finished
                            ? 'DONE'
                            : _resting
                                ? 'SKIP REST'
                                : 'FINISH INTERVAL',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 32, color: NF.border);

  Widget _buildInfoBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8)),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: NF.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                color: NF.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8)),
      ],
    );
  }
}
