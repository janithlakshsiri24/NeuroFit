import 'package:flutter/material.dart';
import '../../config/theme.dart';

class ExercisePreviewScreen extends StatefulWidget {
  final String exerciseName;
  final String assetFolder;
  const ExercisePreviewScreen({super.key, required this.exerciseName, required this.assetFolder});

  static const folders = <String, String>{
    'hm1': 'pushups', 'hm2': 'bodyweight_squat',
    'hm3': 'chair_bench_dips', 'hm4': 'forward_lunges',
    'hm5': 'plank_hold', 'hm6': 'mountain_climbers',
  };

  @override
  State<ExercisePreviewScreen> createState() => _ExercisePreviewScreenState();
}

class _ExercisePreviewScreenState extends State<ExercisePreviewScreen> {
  final _controller = PageController();
  int _step = 0;
  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  void _move(int step) => _controller.animateToPage(step,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: NF.bg,
    appBar: AppBar(title: Text('${widget.exerciseName} Preview')),
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Text(
        'Step ${_step + 1} of 4 · Swipe to continue · Pinch to zoom',
        textAlign: TextAlign.center,
        style: const TextStyle(color: NF.textSecondary),
      )),
      Expanded(child: PageView.builder(
        controller: _controller, itemCount: 4,
        onPageChanged: (step) => setState(() => _step = step),
        itemBuilder: (context, step) => InteractiveViewer(
          minScale: 1, maxScale: 4,
          child: Center(child: Image.asset(
            'assets/guides/${widget.assetFolder}/step_${step + 1}.png',
            fit: BoxFit.contain,
            semanticLabel: '${widget.exerciseName}, guidance step ${step + 1}',
            errorBuilder: (context, error, stack) => const Center(
              child: Text('Could not load this guide image.'),
            ),
          )),
        ),
      )),
      Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        Expanded(child: OutlinedButton(
          onPressed: _step > 0 ? () => _move(_step - 1) : null,
          child: const Text('Previous'),
        )),
        const SizedBox(width: 12),
        Expanded(child: ElevatedButton(
          onPressed: () {
            if (_step < 3) { _move(_step + 1); }
            else { Navigator.pop(context); }
          },
          child: Text(_step < 3 ? 'Next step' : 'Back to workout'),
        )),
      ])),
    ])),
  );
}
