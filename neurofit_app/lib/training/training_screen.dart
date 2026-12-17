import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import 'training_store.dart';
import 'training_notifications.dart';
import 'training_tools.dart';
import 'progression_chart.dart';
import '../widgets/apple_card_button.dart';
import '../config/theme.dart';

class TrainingScreen extends StatefulWidget {
  final int initialTab;
  const TrainingScreen({super.key, this.initialTab = 0});
  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  String? error;
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      try {
        final store = context.read<TrainingStore>();
        await store.initialize(TrainingStore.accountIdFor(auth.user?.id));
        store.autoSync();
      } catch (e) {
        if (mounted) setState(() => error = '$e');
      }
    });
  }

  Future<void> action(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TrainingStore>();
    return DefaultTabController(
        initialIndex: widget.initialTab,
        length: 3,
        child: Scaffold(
          appBar: AppBar(
              title: const Text('Training'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: !store.ready
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => TrainingTools(store: store))),
                ),
                IconButton(
                    onPressed: store.syncing ? null : () => action(store.sync),
                    icon: const Icon(Icons.sync))
              ],
              bottom: const TabBar(tabs: [
                Tab(text: 'Planner'),
                Tab(text: 'History'),
                Tab(text: 'Progress')
              ])),
          body: error != null
              ? Center(child: Text(error!))
              : !store.ready
                  ? const Center(child: CircularProgressIndicator())
                  : Column(children: [
                      if (store.syncMessage != null)
                        Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(store.syncMessage!)),
                      Expanded(
                          child: TabBarView(children: [
                        planner(store),
                        history(store),
                        progress(store)
                      ]))
                    ]),
        ));
  }

  Widget planner(TrainingStore store) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
              color: NF.mintTint, borderRadius: BorderRadius.circular(24)),
          child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BUILD YOUR WEEK.',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        color: NF.accent)),
                SizedBox(height: 8),
                Text('Choose a split. Make it yours. Log every session.',
                    style: TextStyle(color: NF.textSecondary)),
              ]),
        ),
        const Text('Workouts are saved on this phone. Sync requires sign-in.'),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: OutlinedButton.icon(
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Recalibrate this week'),
            onPressed: () => action(() async {
              final health = context.read<HealthProvider>();
              final scores = await health.loadReadinessHistory();
              final result = await store.recalibrateWeek(scores);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(result.reason)),
                );
              }
            }),
          ),
        ),
        Wrap(spacing: 8, children: [
          for (final split in [
            'Push/Pull/Legs',
            'Upper/Lower',
            'Full Body',
            '5×5'
          ])
            ActionChip(
                label: Text(split),
                onPressed: () => action(() => store.starter(split)))
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: () => editRoutine(store),
              icon: const Icon(Icons.add, size: 20),
              label: const Text('New Routine',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              style: FilledButton.styleFrom(
                backgroundColor: NF.action,
                foregroundColor: NF.bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(NF.radiusPill),
                ),
                elevation: 0,
              ),
            ),
          ),
        ),
        for (final routine in store.rows('routine')
          ..sort(
              (a, b) => (a['weekday'] as num).compareTo(b['weekday'] as num)))
          Card(
              child: Column(children: [
            ListTile(
                title: Text('${routine['name']}'),
                subtitle: Text(
                    '${days[(routine['weekday'] as int) - 1]} • ${store.items(routine).length} exercises${routine['intensity'] == 'Recovery' ? ' • Recovery' : routine['deload'] == true ? ' • Deload' : ''}${routine['recalibrationReason'] == null ? '' : '\n${routine['recalibrationReason']}'}'),
                trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => editRoutine(store, routine))),
            for (final item in store.items(routine))
              ListTile(
                  dense: true,
                  title: Text(
                      '${store.exercise(item['exerciseId'])?['name'] ?? 'Exercise'}'),
                  subtitle: Text(
                      '${item['sets']} × ${item['reps']} • ${item['mode']} • rest ${item['rest']}s${item['group'] == '' ? '' : ' • group ${item['group']}'}'),
                  onTap: () => editItem(store, routine, item),
                  trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => action(() => store.edit(
                          'routine', routine['id'], {item['itemId']: null})))),
            Wrap(spacing: 8, children: [
              TextButton(
                  onPressed: () async {
                    final exercise = await Navigator.push<Map<String, dynamic>>(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ExercisePicker(store: store)));
                    if (exercise != null)
                      await action(() => store.edit('routine', routine['id'], {
                            'item:${store.newId()}': {
                              'exerciseId': exercise['id'],
                              'order': store.items(routine).length,
                              'sets': 3,
                              'reps': 10,
                              'rest': 90,
                              'group': '',
                              'mode': 'reps'
                            }
                          }));
                  },
                  child: const Text('Add exercise')),
              FilledButton(
                  onPressed: store.items(routine).isEmpty
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  SessionScreen(routineId: routine['id']))),
                  child: const Text('Start workout')),
              TextButton(
                  onPressed: () => action(() async {
                        if (await TrainingNotifications.instance.permission())
                          await TrainingNotifications.instance.weekly(
                              routine['weekday'], 18, 0, '${routine['name']}',
                              routineId: '${routine['id']}');
                      }),
                  child: const Text('Remind at 18:00')),
              TextButton(
                  onPressed: () => action(() => TrainingNotifications.instance
                      .disableReminder('${routine['id']}')),
                  child: const Text('Turn off reminder'))
            ])
          ]))
      ]);
  static const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  Future<void> editRoutine(TrainingStore store,
      [Map<String, dynamic>? routine]) async {
    final name = TextEditingController(text: routine?['name'] ?? 'My workout');
    var day = routine?['weekday'] as int? ?? DateTime.now().weekday;
    var deload = routine?['deload'] == true;
    final save = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title: const Text('Routine'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: name,
                          decoration: const InputDecoration(labelText: 'Name')),
                      DropdownButton<int>(
                          value: day,
                          items: [
                            for (var i = 1; i <= 7; i++)
                              DropdownMenuItem(
                                  value: i, child: Text(days[i - 1]))
                          ],
                          onChanged: (v) => update(() => day = v!)),
                      SwitchListTile(
                          title: const Text(
                              'Deload: reduce working weight by 40%'),
                          value: deload,
                          onChanged: (v) => update(() => deload = v))
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Save'))
                    ])));
    if (save == true && name.text.trim().isNotEmpty)
      await action(() => store.edit('routine', routine?['id'] ?? store.newId(),
          {'name': name.text.trim(), 'weekday': day, 'deload': deload}));
    name.dispose();
  }

  Future<void> editItem(TrainingStore store, Map<String, dynamic> routine,
      Map<String, dynamic> item) async {
    final fields = {
      for (final key in ['sets', 'reps', 'rest', 'group'])
        key: TextEditingController(text: '${item[key]}')
    };
    var mode = '${item['mode']}';
    final save = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title: const Text('Exercise settings'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      for (final entry in fields.entries)
                        TextField(
                            controller: entry.value,
                            decoration: InputDecoration(
                                labelText: entry.key == 'group'
                                    ? 'Superset group (same name = together)'
                                    : entry.key == 'reps'
                                        ? 'Target reps or seconds'
                                        : entry.key)),
                      DropdownButton<String>(
                          value: mode,
                          items: [
                            for (final v in ['reps', 'timed', 'cardio'])
                              DropdownMenuItem(value: v, child: Text(v))
                          ],
                          onChanged: (v) => update(() => mode = v!))
                    ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Save'))
                    ])));
    if (save == true)
      await action(() async {
        final sets = int.tryParse(fields['sets']!.text),
            reps = int.tryParse(fields['reps']!.text),
            rest = int.tryParse(fields['rest']!.text);
        if (sets == null ||
            sets < 1 ||
            reps == null ||
            reps < 1 ||
            rest == null ||
            rest < 0)
          throw const FormatException(
              'Enter positive sets/targets and a nonnegative rest time');
        await store.edit('routine', routine['id'], {
          item['itemId']: {
            ...item..remove('itemId'),
            'sets': sets,
            'reps': reps,
            'rest': rest,
            'group': fields['group']!.text.trim(),
            'mode': mode
          }
        });
      });
    for (final c in fields.values) {
      c.dispose();
    }
  }

  Widget history(TrainingStore store) {
    final sessions = store.rows('session')
      ..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (sessions.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Start a workout to create your history.',
                style: TextStyle(color: NF.textMuted, fontSize: 15),
              ),
            ),
          ),
        for (final s in sessions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppleCardButton(
              title: '${s['name']}',
              subtitle:
                  '${'${s['date']}'.split('T').first} • ${store.sets(s).length} sets',
              icon: Icons.fitness_center_rounded,
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: s['finished'] == true
                      ? NF.accent.withValues(alpha: 0.16)
                      : NF.warning.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  s['abandoned'] == true
                      ? 'Abandoned'
                      : s['finished'] == true
                          ? 'Finished'
                          : 'In Progress',
                  style: TextStyle(
                    color: s['finished'] == true ? NF.accent : NF.warning,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SessionScreen(
                    routineId: s['routineId'] ?? '',
                    sessionId: s['id'],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget progress(TrainingStore store) {
    final sessions = store.rows('session');
    final ids = sessions
        .expand(store.sets)
        .map((s) => s['exerciseId'] as String)
        .toSet();
    return ListView(padding: const EdgeInsets.all(16), children: [
      ProgressionChartView(store: store),
      const SizedBox(height: 16),
      Text(
          '${sessions.where((s) => s['finished'] == true).length} completed workouts',
          style: const TextStyle(fontSize: 24)),
      const Text('Estimated 1RM uses the Epley formula for sets of 1–12 reps.'),
      const SizedBox(height: 12),
      Text(
          'Body-weight goal: ${store.entity('weight-goal')?['kg'] ?? 'Not set'} kg'),
      for (final weight in (store.rows('weight')
            ..sort((a, b) => '${b['date']}'.compareTo('${a['date']}')))
          .take(7))
        Text('${weight['date']}: ${weight['kg']} kg'),
      const SizedBox(height: 12),
      const Text(
          'Muscle activity (48-hour scheduling estimate, not a medical recovery measure)'),
      Wrap(spacing: 6, children: [
        for (final muscle in store.catalog.map((e) => '${e['target']}').toSet())
          Builder(builder: (_) {
            final dates = sessions
                .where((s) => store.sets(s).any((set) =>
                    store.exercise(set['exerciseId'])?['target'] == muscle &&
                    set['type'] != 'warmup'))
                .map((s) => DateTime.tryParse('${s['date']}'))
                .whereType<DateTime>()
                .toList()
              ..sort();
            final hours = dates.isEmpty
                ? 9999
                : DateTime.now().difference(dates.last).inHours;
            final status = hours < 48
                ? 'Recovering'
                : hours < 168
                    ? 'Trained'
                    : 'Not trained this week';
            return Chip(
                label: Text('$muscle: $status'),
                backgroundColor: hours < 48
                    ? NF.mintTint
                    : hours < 168
                        ? NF.surface
                        : null,
                labelStyle: TextStyle(
                    color: hours < 48 ? NF.accentDim : NF.textSecondary));
          })
      ]),
      Wrap(spacing: 4, runSpacing: 4, children: [
        for (var i = 27; i >= 0; i--)
          Builder(builder: (_) {
            final date = DateTime.now()
                .subtract(Duration(days: i))
                .toIso8601String()
                .substring(0, 10);
            final count =
                sessions.where((s) => '${s['date']}'.startsWith(date)).length;
            return Tooltip(
                message: '$date: $count workouts',
                child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: count > 0 ? NF.mintTint : NF.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${DateTime.parse(date).day}',
                        style: TextStyle(
                            color: count > 0 ? NF.accentDim : NF.textMuted))));
          })
      ]),
      for (final id in ids)
        ListTile(
            title: Text('${store.exercise(id)?['name'] ?? id}'),
            subtitle: Text(
                '${store.historySets(id).length} working sets • latest ${store.lastSet(id)?['weight'] ?? 0} kg'),
            trailing: Text(
                '${store.historySets(id).fold<double>(0, (best, s) => store.estimatedMax(s) > best ? store.estimatedMax(s) : best).toStringAsFixed(1)} kg e1RM')),
    ]);
  }
}

class ExercisePicker extends StatefulWidget {
  final TrainingStore store;
  const ExercisePicker({super.key, required this.store});
  @override
  State<ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<ExercisePicker> {
  String query = '', muscle = 'All', equipment = 'All';
  Future<void> custom() async {
    final name = TextEditingController(),
        target = TextEditingController(),
        gear = TextEditingController(),
        instructions = TextEditingController();
    final save = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Custom exercise'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final entry in {
                    'Name': name,
                    'Target muscle': target,
                    'Equipment': gear,
                    'Instructions': instructions
                  }.entries)
                    TextField(
                        controller: entry.value,
                        decoration: InputDecoration(labelText: entry.key)),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Save'))
                ]));
    if (save == true && name.text.trim().isNotEmpty) {
      final id = widget.store.newId();
      await widget.store.edit('exercise', id, {
        'name': name.text.trim(),
        'target': target.text.trim(),
        'equipment': gear.text.trim(),
        'instructions': {'en': instructions.text.trim()}
      });
      if (mounted) setState(() {});
    }
    for (final c in [name, target, gear, instructions]) {
      c.dispose();
    }
  }

  Future<void> detail(Map<String, dynamic> exercise) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                ExerciseDetail(store: widget.store, exercise: exercise)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.store.exercises;
    final muscles = catalog
        .map((e) => '${e['target'] ?? 'custom'}')
        .toSet()
        .toList()
      ..sort();
    final equipments = catalog
        .map((e) => '${e['equipment'] ?? 'custom'}')
        .toSet()
        .toList()
      ..sort();
    final filtered = catalog
        .where((e) =>
            '${e['name']}'.toLowerCase().contains(query.toLowerCase()) &&
            (muscle == 'All' || e['target'] == muscle) &&
            (equipment == 'All' || e['equipment'] == equipment))
        .toList();
    return Scaffold(
        appBar: AppBar(title: Text('Exercises (${filtered.length})'), actions: [
          IconButton(onPressed: custom, icon: const Icon(Icons.add))
        ]),
        body: Column(children: [
          TextField(
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Search exercises'),
              onChanged: (v) => setState(() => query = v)),
          Row(children: [
            Expanded(
                child: DropdownButton<String>(
                    isExpanded: true,
                    value: muscle,
                    items: [
                      for (final m in ['All', ...muscles])
                        DropdownMenuItem(value: m, child: Text(m))
                    ],
                    onChanged: (v) => setState(() => muscle = v!))),
            Expanded(
                child: DropdownButton<String>(
                    isExpanded: true,
                    value: equipment,
                    items: [
                      for (final e in ['All', ...equipments])
                        DropdownMenuItem(value: e, child: Text(e))
                    ],
                    onChanged: (v) => setState(() => equipment = v!)))
          ]),
          Expanded(
              child: ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final e = filtered[i];
                    return ListTile(
                        title: Text('${e['name']}'),
                        subtitle: Text('${e['target']} • ${e['equipment']}'),
                        onTap: () => Navigator.pop(context, e),
                        trailing: IconButton(
                            icon: const Icon(Icons.info_outline),
                            onPressed: () => detail(e)));
                  }))
        ]));
  }
}

class SessionScreen extends StatefulWidget {
  final String routineId;
  final String? sessionId;
  const SessionScreen({super.key, required this.routineId, this.sessionId});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  String? id, error;
  DateTime? restEnd;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final store = context.read<TrainingStore>();
      id = widget.sessionId ?? store.newId();
      if (widget.sessionId == null) {
        final r = store.entity(widget.routineId)!;
        await store.edit('session', id!, {
          'routineId': widget.routineId,
          'name': r['name'],
          'date': DateTime.now().toIso8601String(),
          'finished': false,
          'snapshot': store.items(r),
          'deload': r['deload']
        });
      }
      if (mounted) setState(() {});
    });
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && restEnd != null) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> log(TrainingStore store, Map<String, dynamic> item,
      [Map<String, dynamic>? existing]) async {
    final previous = existing ?? store.lastSet(item['exerciseId']);
    final session = store.entity(id!)!;
    final isCardioMode = item['mode'] == 'cardio';
    final weight = TextEditingController(
        text:
            '${existing?['weight'] ?? ((previous?['weight'] as num? ?? 0) * (session['deload'] == true ? 0.6 : 1))}');
    final reps =
        TextEditingController(text: '${previous?['reps'] ?? item['reps']}');
    final seconds = TextEditingController(text: '${previous?['seconds'] ?? 0}');
    final distance = TextEditingController(
        text: existing?['distance'] != null
            ? '${existing!['distance']}'
            : (previous?['distance'] != null
                ? '${previous!['distance']}'
                : ''));
    final rir = TextEditingController(text: '${previous?['rir'] ?? ''}');
    final rpe = TextEditingController(text: '${previous?['rpe'] ?? ''}');
    final side = TextEditingController(text: '${previous?['side'] ?? 'both'}');
    var type = '${existing?['type'] ?? 'working'}';
    var isCardio = isCardioMode ||
        (existing?['distance'] != null && (existing!['distance'] as num) > 0);

    final save = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title:
                        Text('${store.exercise(item['exerciseId'])?['name']}'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ChoiceChip(
                            label: const Text('Strength'),
                            selected: !isCardio,
                            onSelected: (v) => update(() => isCardio = !v),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Cardio / Distance'),
                            selected: isCardio,
                            onSelected: (v) => update(() => isCardio = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (isCardio) ...[
                        TextField(
                            controller: distance,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Distance (km)')),
                        TextField(
                            controller: seconds,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Duration (seconds)')),
                        if (double.tryParse(distance.text) != null &&
                            double.tryParse(distance.text)! > 0 &&
                            int.tryParse(seconds.text) != null &&
                            int.tryParse(seconds.text)! > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              'Pace: ${(int.parse(seconds.text) / 60.0 / double.parse(distance.text)).toStringAsFixed(2)} min/km',
                              style: const TextStyle(
                                  color: NF.accent,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                      ] else ...[
                        for (final entry in {
                          'Load kg (0 for bodyweight)': weight,
                          'Reps': reps,
                          'Seconds': seconds,
                          'RIR (0–10)': rir,
                        }.entries)
                          TextField(
                              controller: entry.value,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration:
                                  InputDecoration(labelText: entry.key)),
                      ],
                      TextField(
                          controller: rpe,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'RPE (1–10)')),
                      if (!isCardio)
                        TextField(
                            controller: side,
                            decoration: const InputDecoration(
                                labelText: 'Side: both / left / right')),
                      DropdownButton<String>(
                          value: type,
                          items: [
                            for (final t in [
                              'working',
                              'warmup',
                              'drop',
                              'rest-pause'
                            ])
                              DropdownMenuItem(value: t, child: Text(t))
                          ],
                          onChanged: (v) => update(() => type = v!))
                    ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Save set'))
                    ])));
    if (save == true) {
      try {
        final load = double.tryParse(weight.text) ?? 0,
            count = int.tryParse(reps.text) ?? 0,
            duration = int.tryParse(seconds.text) ?? 0,
            dist = double.tryParse(distance.text),
            effort = double.tryParse(rpe.text),
            reserve = double.tryParse(rir.text);
        if (load < 0 ||
            count < 0 ||
            duration < 0 ||
            (count == 0 && duration == 0 && (dist == null || dist <= 0)) ||
            (!isCardio &&
                !['both', 'left', 'right'].contains(side.text.trim())) ||
            (rpe.text.isNotEmpty &&
                (effort == null || effort < 1 || effort > 10)) ||
            (rir.text.isNotEmpty &&
                (reserve == null || reserve < 0 || reserve > 10))) {
          throw const FormatException(
              'Check load, reps/time, distance, side, and effort values');
        }
        final best = store.bestWeight(item['exerciseId']);
        await store.edit('session', id!, {
          (existing?['setId'] ?? 'set:${store.newId()}'): {
            'exerciseId': item['exerciseId'],
            'itemId': item['itemId'],
            'weight': load,
            'reps': count,
            'seconds': duration,
            if (dist != null && dist > 0) 'distance': dist,
            'rir': reserve,
            'rpe': effort,
            'side': side.text.trim(),
            'type': type,
            'at': existing?['at'] ?? DateTime.now().toIso8601String()
          }
        });
        restEnd = DateTime.now()
            .add(Duration(seconds: (item['rest'] as num).toInt()));
        if (mounted) {
          setState(() {});
          if (existing == null && type != 'warmup' && load > best && best > 0) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('New load personal record!')));
          }
        }
        try {
          await TrainingNotifications.instance.rest(restEnd!);
        } catch (_) {}
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
    for (final c in [weight, reps, seconds, distance, rir, rpe, side]) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TrainingStore>();
    final s = id == null ? null : store.entity(id!);
    final remaining = restEnd?.difference(DateTime.now()).inSeconds ?? 0;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Workout')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final rawItems = (s['snapshot'] as List? ??
            store
                .sets(s)
                .map((set) => {
                      'exerciseId': set['exerciseId'],
                      'itemId': set['itemId'],
                      'sets': 0,
                      'reps': set['reps'],
                      'rest': 90,
                      'group': '',
                      'mode': 'reps',
                    })
                .fold<Map<String, Map<String, dynamic>>>({}, (items, item) {
                  items['${item['exerciseId']}'] = item;
                  return items;
                })
                .values
                .toList())
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // Group items into superset groups or standalone blocks
    final supersetMap = <String, List<Map<String, dynamic>>>{};
    final standaloneItems = <Map<String, dynamic>>[];
    for (final item in rawItems) {
      final grp = '${item['group'] ?? ''}'.trim();
      if (grp.isNotEmpty) {
        supersetMap.putIfAbsent(grp, () => []).add(item);
      } else {
        standaloneItems.add(item);
      }
    }

    return Scaffold(
        appBar: AppBar(title: Text('${s['name'] ?? 'Workout'}')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (remaining > 0)
            ListTile(
                title: Text('Rest: ${remaining}s'),
                trailing: TextButton(
                    onPressed: () => setState(() => restEnd = null),
                    child: const Text('Skip'))),
          // Superset blocks
          for (final entry in supersetMap.entries)
            Builder(builder: (_) {
              final groupName = entry.key;
              final groupItems = entry.value;
              final targetRounds = groupItems.fold<int>(0,
                  (maxS, it) => max(maxS, (it['sets'] as num?)?.toInt() ?? 0));
              final itemSets = groupItems
                  .map((it) => store
                      .sets(s)
                      .where((v) =>
                          v['exerciseId'] == it['exerciseId'] &&
                          (s['snapshot'] == null ||
                              v['itemId'] == it['itemId']))
                      .toList())
                  .toList();
              final minSetsDone = itemSets.fold<int>(
                  9999, (minS, list) => min(minS, list.length));
              final completedRounds = minSetsDone == 9999 ? 0 : minSetsDone;
              final currentRound =
                  min(completedRounds + 1, max(1, targetRounds));

              // Determine next exercise in superset sequence
              Map<String, dynamic>? nextItemToLog;
              for (var i = 0; i < groupItems.length; i++) {
                if (itemSets[i].length < currentRound) {
                  nextItemToLog = groupItems[i];
                  break;
                }
              }

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                      color: NF.amber.withValues(alpha: 0.4), width: 1.5),
                ),
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: NF.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt,
                                    color: NF.amber, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  'SUPERSET ${groupName.toUpperCase()}',
                                  style: const TextStyle(
                                    color: NF.amber,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Round $currentRound of $targetRounds',
                            style: const TextStyle(
                                color: NF.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                      if (nextItemToLog != null &&
                          currentRound <= targetRounds) ...[
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text(
                            'Log Set for: ${store.exercise(nextItemToLog['exerciseId'])?['name'] ?? nextItemToLog['exerciseId']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => log(store, nextItemToLog!),
                        ),
                      ],
                      const Divider(height: 24),
                      for (var i = 0; i < groupItems.length; i++)
                        Builder(builder: (_) {
                          final item = groupItems[i];
                          final sets = itemSets[i];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${store.exercise(item['exerciseId'])?['name']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${sets.length}/${item['sets']} sets • ${item['mode']}',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.add),
                                  onPressed: () => log(store, item),
                                ),
                              ),
                              for (final set in sets) _buildSetTile(store, set),
                              if (i < groupItems.length - 1)
                                const Divider(height: 16, thickness: 0.5),
                            ],
                          );
                        }),
                    ],
                  ),
                ),
              );
            }),
          // Standalone exercises
          for (final item in standaloneItems)
            Builder(builder: (_) {
              final sets = store
                  .sets(s)
                  .where((v) =>
                      v['exerciseId'] == item['exerciseId'] &&
                      (s['snapshot'] == null || v['itemId'] == item['itemId']))
                  .toList();
              return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(children: [
                    ListTile(
                        title: Text(
                            '${store.exercise(item['exerciseId'])?['name']}'),
                        subtitle: Text(
                            '${sets.length}/${item['sets']} sets • ${item['mode']}'),
                        trailing: IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () => log(store, item))),
                    for (final set in sets) _buildSetTile(store, set),
                  ]));
            }),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(NF.radiusPill),
              boxShadow: store.sets(s).isEmpty ? null : NF.voltGlow,
            ),
            child: FilledButton(
                onPressed: store.sets(s).isEmpty
                    ? null
                    : () async {
                        await store.edit('session', id!, {
                          'finished': true,
                          'finishedAt': DateTime.now().toIso8601String()
                        });
                        store.autoSync();
                        if (context.mounted) Navigator.pop(context);
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: NF.action,
                  foregroundColor: NF.bg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(NF.radiusPill),
                  ),
                ),
                child: const Text('Finish Workout',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: 0.3))),
          )
        ]));
  }

  Widget _buildSetTile(TrainingStore store, Map<String, dynamic> set) {
    final isDistance = set['distance'] != null && (set['distance'] as num) > 0;
    final distNum = (set['distance'] as num?)?.toDouble() ?? 0;
    final secNum = (set['seconds'] as num?)?.toInt() ?? 0;
    final pace = (distNum > 0 && secNum > 0)
        ? (secNum / 60.0 / distNum).toStringAsFixed(2)
        : null;

    final title = isDistance
        ? '$distNum km • ${secNum}s${pace != null ? ' ($pace min/km)' : ''}'
        : '${set['weight']} kg × ${set['reps']} • ${secNum}s';

    return ListTile(
      title: Text(title),
      subtitle: Text(
          '${set['type']} • ${set['side']} • RIR ${set['rir'] ?? '—'} / RPE ${set['rpe'] ?? '—'}'),
      onTap: () {
        final rawSnapshot = (store.entity(id!)?['snapshot'] as List?) ?? [];
        final item = rawSnapshot.firstWhere(
          (it) => it['exerciseId'] == set['exerciseId'],
          orElse: () => {
            'exerciseId': set['exerciseId'],
            'itemId': set['itemId'],
            'sets': 0,
            'reps': set['reps'],
            'rest': 90,
            'group': '',
            'mode': isDistance ? 'cardio' : 'reps',
          },
        );
        log(store, Map<String, dynamic>.from(item as Map), set);
      },
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () => store.edit('session', id!, {set['setId']: null}),
      ),
    );
  }
}

class ExerciseDetail extends StatefulWidget {
  final TrainingStore store;
  final Map<String, dynamic> exercise;
  const ExerciseDetail(
      {super.key, required this.store, required this.exercise});
  @override
  State<ExerciseDetail> createState() => _ExerciseDetailState();
}

class _ExerciseDetailState extends State<ExerciseDetail> {
  VideoPlayerController? video;
  String? path, error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    path = widget.store.entity('media:${widget.exercise['id']}')?['path'];
    if (path != null &&
        File(path!).existsSync() &&
        ['mp4', 'mov', 'm4v'].contains(path!.split('.').last.toLowerCase())) {
      video = VideoPlayerController.file(File(path!));
      try {
        await video!.initialize();
        await video!.setLooping(true);
      } catch (e) {
        error = '$e';
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    video?.dispose();
    super.dispose();
  }

  Future<void> attach() async {
    try {
      final selected = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: [
            'gif',
            'png',
            'jpg',
            'jpeg',
            'mp4',
            'mov',
            'm4v'
          ]);
      if (selected == null || selected.files.single.path == null) return;
      final source = selected.files.single;
      final dir = await getApplicationDocumentsDirectory();
      final target =
          '${dir.path}/exercise-${widget.store.newId()}.${source.extension}';
      await File(source.path!).copy(target);
      await widget.store
          .edit('settings', 'media:${widget.exercise['id']}', {'path': target});
      await video?.dispose();
      video = null;
      await load();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text('${widget.exercise['name']}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${widget.exercise['target']} • ${widget.exercise['equipment']}'),
        if (error != null) Text(error!),
        if (video?.value.isInitialized == true)
          AspectRatio(
              aspectRatio: video!.value.aspectRatio,
              child: VideoPlayer(video!)),
        if (video?.value.isInitialized == true)
          TextButton(
              onPressed: () => setState(() {
                    video!.value.isPlaying ? video!.pause() : video!.play();
                  }),
              child: Text(video!.value.isPlaying ? 'Pause' : 'Play')),
        if (path != null && video == null && File(path!).existsSync())
          Image.file(File(path!),
              errorBuilder: (_, __, ___) =>
                  const Text('Media could not be displayed')),
        const SizedBox(height: 16),
        Text(
            '${(widget.exercise['instructions'] as Map?)?['en'] ?? widget.exercise['description'] ?? 'No instructions available'}'),
        TextButton(
            onPressed: attach,
            child: const Text('Attach your own image, animation or video')),
        const Text(
            'Attached media stays on this phone. Only attach media you have permission to use.'),
      ]));
}
