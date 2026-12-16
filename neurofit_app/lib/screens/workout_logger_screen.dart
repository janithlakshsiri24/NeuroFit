import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/neurofit_theme.dart';
import '../training/training_store.dart';
import '../widgets/bento_card.dart';
import 'vision_coach_hud.dart';

class WorkoutLoggerScreen extends StatefulWidget {
  const WorkoutLoggerScreen({super.key});
  @override
  State<WorkoutLoggerScreen> createState() => _WorkoutLoggerScreenState();
}

class _WorkoutLoggerScreenState extends State<WorkoutLoggerScreen> {
  String? _sessionId;
  DateTime? _restEnd;
  Timer? _ticker;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _restEnd != null) setState(() {});
    });
  }

  Future<void> _initialize() async {
    final store = context.read<TrainingStore>();
    final userId =
        TrainingStore.accountIdFor(context.read<AuthProvider>().user?.id);
    if (!store.ready || store.uid != userId) await store.initialize(userId);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _start(TrainingStore store, Map<String, dynamic> routine) async {
    final id = store.newId();
    await store.edit('session', id, {
      'routineId': routine['id'],
      'name': routine['name'],
      'date': DateTime.now().toIso8601String(),
      'finished': false,
      'snapshot': store.items(routine),
      'deload': routine['deload'],
    });
    if (mounted) setState(() => _sessionId = id);
  }

  Future<void> _log(TrainingStore store, Map<String, dynamic> item,
      {Map<String, dynamic>? existing}) async {
    final previous = existing ?? store.lastSet('${item['exerciseId']}');
    final weight = TextEditingController(text: '${previous?['weight'] ?? 0}');
    final reps = TextEditingController(
        text: '${previous?['reps'] ?? item['reps'] ?? 10}');
    try {
      final save = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          backgroundColor: NeuroFitTokens.elevated,
          builder: (sheet) => Padding(
                padding: EdgeInsets.fromLTRB(
                    16, 20, 16, MediaQuery.viewInsetsOf(sheet).bottom + 24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${store.exercise('${item['exerciseId']}')?['name'] ?? 'Exercise'}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                            child: TextField(
                                controller: weight,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Weight (kg)'))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: TextField(
                                controller: reps,
                                keyboardType: TextInputType.number,
                                decoration:
                                    const InputDecoration(labelText: 'Reps'))),
                      ]),
                      const SizedBox(height: 18),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              onPressed: () => Navigator.pop(sheet, true),
                              child: const Text('Save set'))),
                    ]),
              ));
      if (save != true) return;
      final kg = double.tryParse(weight.text);
      final count = int.tryParse(reps.text);
      if (kg == null || kg < 0 || count == null || count < 1) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Enter a valid weight and at least one rep.')));
        }
        return;
      }
      final setId = existing == null
          ? 'set:${store.newId()}'
          : existing['setId'] as String;
      await store.edit('session', _sessionId!, {
        setId: {
          'exerciseId': item['exerciseId'],
          'itemId': item['itemId'],
          'weight': kg,
          'reps': count,
          'seconds': 0,
          'type': 'working',
          'at': existing?['at'] ?? DateTime.now().toIso8601String(),
        },
      });
      if (mounted) {
        setState(() => _restEnd = DateTime.now()
            .add(Duration(seconds: (item['rest'] as num?)?.toInt() ?? 90)));
      }
    } finally {
      weight.dispose();
      reps.dispose();
    }
  }

  Future<void> _finish(TrainingStore store) async {
    final session = store.entity(_sessionId!);
    if (session == null || store.sets(session).isEmpty) return;
    await store.edit('session', _sessionId!, {
      'finished': true,
      'finishedAt': DateTime.now().toIso8601String(),
    });
    store.autoSync();
    if (mounted)
      setState(() {
        _sessionId = null;
        _restEnd = null;
      });
  }

  Future<void> _abandon(TrainingStore store) async {
    if (_sessionId == null) return;
    await store.edit('session', _sessionId!, {
      'finished': false,
      'abandoned': true,
      'finishedAt': DateTime.now().toIso8601String(),
    });
    store.autoSync();
    if (mounted)
      setState(() {
        _sessionId = null;
        _restEnd = null;
      });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TrainingStore>();
    final session = _sessionId == null ? null : store.entity(_sessionId!);
    final routines = store.rows('routine');
    final items = session == null
        ? <Map<String, dynamic>>[]
        : ((session['snapshot'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
    final remaining =
        math.max(0, _restEnd?.difference(DateTime.now()).inSeconds ?? 0);
    return Scaffold(
      body: SafeArea(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 160),
              children: [
            const Text('Workout',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
                session == null
                    ? 'CHOOSE A ROUTINE'
                    : '${session['name']}'.toUpperCase(),
                style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: NeuroFitTokens.cyan)),
            const SizedBox(height: 18),
            if (!store.ready)
              const Center(child: CircularProgressIndicator())
            else if (session == null) ...[
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/workout'),
                        child: const Text('Explore plans'))),
                const SizedBox(width: 12),
                Expanded(
                    child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/training'),
                        child: const Text('Manage routines'))),
              ]),
              const SizedBox(height: 16),
              if (routines.isEmpty)
                BentoCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('No routines yet',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      const Text(
                          'Create a starter strength routine to begin logging.',
                          style:
                              TextStyle(color: NeuroFitTokens.textSecondary)),
                      const SizedBox(height: 16),
                      FilledButton(
                          onPressed: () => store.starter('Push/Pull/Legs'),
                          child: const Text('Create starter routine')),
                    ])),
              for (final routine in routines)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: BentoCard(
                        onTap: () => _start(store, routine),
                        child: Row(children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('${routine['name']}',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 5),
                                Text('${store.items(routine).length} exercises',
                                    style: const TextStyle(
                                        color: NeuroFitTokens.textSecondary)),
                              ])),
                          const Icon(Icons.arrow_forward,
                              color: NeuroFitTokens.cyan),
                        ]))),
            ] else ...[
              for (final item in items)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ExerciseCard(
                        item: item,
                        store: store,
                        sets: store
                            .sets(session)
                            .where((e) => e['itemId'] == item['itemId'])
                            .toList(),
                        onAdd: () => _log(store, item),
                        onEdit: (set) => _log(store, item, existing: set),
                        onCamera: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => VisionCoachHud(
                                    sessionId: _sessionId,
                                    exerciseName:
                                        '${store.exercise('${item['exerciseId']}')?['name'] ?? 'Exercise'}'))))),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                      onPressed: store.sets(session).isEmpty
                          ? null
                          : () => _finish(store),
                      child: const Text('Finish workout'))),
              TextButton(
                onPressed: () => _abandon(store),
                child: const Text('Abandon workout'),
              ),
            ],
          ])),
      bottomSheet: session == null
          ? null
          : Container(
              color: NeuroFitTokens.canvas,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              child: BentoCard(
                  elevated: true,
                  child: Row(children: [
                    const Icon(Icons.timer_outlined,
                        color: NeuroFitTokens.lime),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('REST TIMER',
                              style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.2,
                                  color: NeuroFitTokens.textSecondary)),
                          Text(
                              '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                  fontSize: 25,
                                  fontFeatures: [
                                    FontFeature.tabularFigures()
                                  ])),
                        ])),
                    TextButton(
                        onPressed: remaining == 0
                            ? null
                            : () => setState(() => _restEnd = null),
                        child: const Text('Skip')),
                  ])),
            ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard(
      {required this.item,
      required this.store,
      required this.sets,
      required this.onAdd,
      required this.onEdit,
      required this.onCamera});
  final Map<String, dynamic> item;
  final TrainingStore store;
  final List<Map<String, dynamic>> sets;
  final VoidCallback onAdd, onCamera;
  final void Function(Map<String, dynamic>) onEdit;
  @override
  Widget build(BuildContext context) {
    final name =
        '${store.exercise('${item['exerciseId']}')?['name'] ?? 'Exercise'}';
    return BentoCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(name,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700))),
        IconButton(
            onPressed: ['squat', 'push', 'plank', 'lunge']
                    .any((movement) => name.toLowerCase().contains(movement))
                ? onCamera
                : null,
            tooltip: 'AI Camera Form Check',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.camera_alt_outlined,
                color: NeuroFitTokens.cyan)),
      ]),
      Text('${sets.length}/${item['sets'] ?? 0} sets',
          style: const TextStyle(
              color: NeuroFitTokens.textSecondary, fontSize: 12)),
      const SizedBox(height: 12),
      const Row(children: [
        Expanded(child: Text('SET', style: _header)),
        Expanded(child: Text('PREVIOUS', style: _header)),
        Expanded(child: Text('KG', style: _header)),
        Expanded(child: Text('REPS', style: _header)),
        SizedBox(width: 30, child: Text('✓', style: _header)),
      ]),
      for (var i = 0; i < sets.length; i++)
        InkWell(
          onTap: () => onEdit(sets[i]),
          child: SizedBox(
              height: 48,
              child: Row(children: [
                Expanded(child: Text('${i + 1}')),
                Expanded(
                    child: Text(
                        '${store.lastSet('${item['exerciseId']}')?['weight'] ?? '—'}')),
                Expanded(child: Text('${sets[i]['weight']}')),
                Expanded(child: Text('${sets[i]['reps']}')),
                const SizedBox(
                    width: 30,
                    child: Icon(Icons.check,
                        color: NeuroFitTokens.lime, size: 18)),
              ])),
        ),
      SizedBox(
          width: double.infinity,
          child: OutlinedButton(
              onPressed: onAdd,
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              child: const Text('Add set'))),
    ]));
  }

  static const _header = TextStyle(
      fontSize: 9,
      letterSpacing: .8,
      color: NeuroFitTokens.textSecondary,
      fontWeight: FontWeight.w700);
}
