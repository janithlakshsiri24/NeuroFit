import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'training_store.dart';
import 'training_import.dart';

class TrainingTools extends StatefulWidget {
  final TrainingStore store;
  const TrainingTools({super.key, required this.store});
  @override
  State<TrainingTools> createState() => _TrainingToolsState();
}

class _TrainingToolsState extends State<TrainingTools> {
  String source = 'NeuroFit JSON';
  bool pounds = false, busy = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    try {
      await widget.store.request('/training/admin');
      if (mounted) setState(() => _isAdmin = true);
    } catch (_) {
      if (mounted) setState(() => _isAdmin = false);
    }
  }

  Future<void> perform(Future<void> Function() fn) async {
    setState(() => busy = true);
    try {
      await fn();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Training tools')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        TextButton(
            onPressed: busy ? null : () => perform(coach),
            child: const Text('AI coach: draft and review a plan')),
        if (_isAdmin)
          TextButton(
              onPressed: busy ? null : () => perform(admin),
              child: const Text('Administrator activity')),
        const Text('Import workout history', style: TextStyle(fontSize: 22)),
        DropdownButton<String>(
            value: source,
            items: [
              for (final s in [
                'NeuroFit JSON',
                'FitNotes',
                'Strong',
                'Hevy',
                'Apple Health XML'
              ])
                DropdownMenuItem(value: s, child: Text(s))
            ],
            onChanged: busy ? null : (v) => setState(() => source = v!)),
        SwitchListTile(
            title: const Text('CSV weights are in pounds'),
            subtitle:
                const Text('Used when the file does not identify the unit.'),
            value: pounds,
            onChanged: (v) => setState(() => pounds = v)),
        FilledButton(
            onPressed: busy ? null : () => perform(import),
            child: const Text('Choose file and preview')),
        const Divider(),
        FilledButton(
            onPressed: busy
                ? null
                : () => perform(() async {
                      final directory = await getTemporaryDirectory();
                      final file = File(
                          '${directory.path}/neurofit-${DateTime.now().millisecondsSinceEpoch}.json');
                      await file.writeAsString(
                          const JsonEncoder.withIndent('  ')
                              .convert(widget.store.export()));
                      await Share.shareXFiles([XFile(file.path)],
                          text: 'NeuroFit training backup');
                    }),
            child: const Text('Share JSON backup')),
        TextButton(
            onPressed: busy
                ? null
                : () => perform(() async {
                      final doc = pw.Document();
                      doc.addPage(pw.MultiPage(
                          build: (_) => [
                                pw.Text('NeuroFit weekly plan',
                                    style: pw.TextStyle(fontSize: 24)),
                                for (final r in widget.store.rows('routine'))
                                  pw.Column(
                                      crossAxisAlignment:
                                          pw.CrossAxisAlignment.start,
                                      children: [
                                        pw.SizedBox(height: 16),
                                        pw.Text(
                                            '${r['name']} - day ${r['weekday']}'),
                                        for (final item
                                            in widget.store.items(r))
                                          pw.Text(
                                              '${widget.store.exercise(item['exerciseId'])?['name']}: ${item['sets']} x ${item['reps']}, rest ${item['rest']}s')
                                      ])
                              ]));
                      await Printing.layoutPdf(onLayout: (_) => doc.save());
                    }),
            child: const Text('Print or share plan PDF')),
        const Divider(),
        TextButton(
            onPressed: () => plates(),
            child: const Text('Barbell plate calculator')),
        TextButton(
            onPressed: () => weight(),
            child: const Text('Record weight and goal')),
        if (widget.store.conflicts.isNotEmpty)
          const Text('Review simultaneous edits'),
        for (final conflict in widget.store.conflicts.toList())
          ListTile(
              title: Text('${conflict['field']}'),
              subtitle: Text(
                  'Option A: ${conflict['left']}\nOption B: ${conflict['right']}'),
              trailing: PopupMenuButton<String>(
                  itemBuilder: (_) => [
                        const PopupMenuItem(
                            value: 'left', child: Text('Keep A')),
                        const PopupMenuItem(
                            value: 'right', child: Text('Keep B'))
                      ],
                  onSelected: (v) => perform(() => widget.store.edit(
                      conflict['kind'],
                      conflict['entity'],
                      {conflict['field']: conflict[v]})))),
      ]));
  Future<void> import() async {
    final file = await FilePicker.platform.pickFiles(withData: true);
    if (file == null) return;
    final bytes = file.files.single.bytes ??
        await File(file.files.single.path!).readAsBytes();
    final preview =
        parseTrainingImport(utf8.decode(bytes), source, pounds: pounds);
    if (!mounted) return;
    final approved = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Import preview'),
                content: SingleChildScrollView(
                    child: Text(
                        '${preview.records.length} records\n${preview.warnings.take(15).join('\n')}\nMatching record IDs will be updated.')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Import'))
                ]));
    if (approved == true) await applyTrainingImport(widget.store, preview);
  }

  Future<void> admin() async {
    final response = await widget.store.request('/training/admin');
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Administrator activity'),
                content: SizedBox(
                    width: 500,
                    child: SingleChildScrollView(
                        child: Text(
                            'Accounts: ${(response['profiles'] as List).length}\nEdits: ${response['edits']}\n${(response['activity'] as List).map((e) => '${e['at']} • ${e['action']} • ${e['uid']}').join('\n')}'))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'))
                ]));
  }

  Future<void> coach() async {
    final goal = TextEditingController(text: 'Build strength'),
        gear = TextEditingController(text: 'Barbell and dumbbells');
    var days = 3;
    final request = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title: const Text('Coach draft'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text(
                          'Requires a provider or local model configured on your backend. Your goal and recent sessions are sent to that provider.'),
                      TextField(
                          controller: goal,
                          decoration: const InputDecoration(labelText: 'Goal')),
                      TextField(
                          controller: gear,
                          decoration:
                              const InputDecoration(labelText: 'Equipment')),
                      DropdownButton<int>(
                          value: days,
                          items: [
                            for (var i = 1; i <= 7; i++)
                              DropdownMenuItem(value: i, child: Text('$i days'))
                          ],
                          onChanged: (v) => update(() => days = v!))
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Request draft'))
                    ])));
    final goalText = goal.text, gearText = gear.text;
    goal.dispose();
    gear.dispose();
    if (request != true) return;
    final response = await widget.store.request('/training/coach', body: {
      'goal': goalText,
      'days': days,
      'equipment': gearText,
      'history': widget.store.rows('session').take(20).toList()
    });
    final draft = Map<String, dynamic>.from(response['draft'] as Map);
    if (!mounted) return;
    final approved = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text('${draft['name']}'),
                content: SingleChildScrollView(
                    child: Text(
                        '${draft['explanation']}\n\n${(draft['days'] as List).map((d) => 'Day ${d['weekday']}: ${d['name']}\n${(d['exercises'] as List).map((e) => '${e['name']} - ${e['sets']} x ${e['reps']}, rest ${e['rest']}s').join('\n')}').join('\n\n')}\n\nReview exercise choices and loads before training.')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Discard')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Add routines'))
                ]));
    if (approved != true) return;
    for (final day in draft['days'] as List) {
      final fields = <String, dynamic>{
        'name': day['name'],
        'weekday': day['weekday'],
        'deload': false
      };
      var order = 0;
      for (final exercise in day['exercises'] as List) {
        final matches = widget.store.exercises.where((e) =>
            '${e['name']}'.toLowerCase() ==
            '${exercise['name']}'.toLowerCase());
        String exerciseId;
        if (matches.isEmpty) {
          exerciseId = widget.store.newId();
          await widget.store.edit('exercise', exerciseId, {
            'name': exercise['name'],
            'target': 'custom',
            'equipment': gearText,
            'instructions': {
              'en': 'Coach suggestion. Confirm technique before use.'
            }
          });
        } else {
          exerciseId = matches.first['id'];
        }
        fields['item:${widget.store.newId()}'] = {
          'exerciseId': exerciseId,
          'order': order++,
          'sets': exercise['sets'],
          'reps': exercise['reps'],
          'rest': exercise['rest'],
          'group': '',
          'mode': 'reps'
        };
      }
      await widget.store.edit('routine', widget.store.newId(), fields);
    }
  }

  Future<void> plates() async {
    final load = TextEditingController(text: '100'),
        bar = TextEditingController(text: '20'),
        inventory = TextEditingController(text: '20,20,15,10,5,2.5,1.25');
    String result = '';
    await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title: const Text('Plate calculator (kg)'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: load,
                          decoration:
                              const InputDecoration(labelText: 'Total weight')),
                      TextField(
                          controller: bar,
                          decoration:
                              const InputDecoration(labelText: 'Bar weight')),
                      TextField(
                          controller: inventory,
                          decoration: const InputDecoration(
                              labelText: 'Available pairs, comma separated')),
                      Text(result)
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () {
                            try {
                              final target = double.parse(load.text),
                                  barWeight = double.parse(bar.text),
                                  pairs = inventory.text
                                      .split(',')
                                      .map((v) => double.parse(v.trim()))
                                      .toList();
                              if (!target.isFinite ||
                                  !barWeight.isFinite ||
                                  target < barWeight ||
                                  barWeight < 0 ||
                                  pairs.any((p) => !p.isFinite || p <= 0))
                                throw const FormatException('Check weights');
                              final answer =
                                  calculatePlates(target, barWeight, pairs);
                              update(() => result =
                                  'Each side: ${answer['pairs']}\nUnfilled total: ${answer['remainder']} kg');
                            } catch (e) {
                              update(() => result = '$e');
                            }
                          },
                          child: const Text('Calculate')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'))
                    ])));
    for (final c in [load, bar, inventory]) {
      c.dispose();
    }
  }

  Future<void> weight() async {
    final value = TextEditingController(),
        goal = TextEditingController(
            text: '${widget.store.entity('weight-goal')?['kg'] ?? ''}');
    final save = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Body weight (kg)'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: value,
                      decoration:
                          const InputDecoration(labelText: 'Today’s weight')),
                  TextField(
                      controller: goal,
                      decoration:
                          const InputDecoration(labelText: 'Goal weight'))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Save'))
                ]));
    if (save == true)
      await perform(() async {
        final kg = double.tryParse(value.text),
            target = double.tryParse(goal.text);
        if (kg == null ||
            !kg.isFinite ||
            kg <= 0 ||
            kg > 700 ||
            target == null ||
            !target.isFinite ||
            target <= 0 ||
            target > 700) throw const FormatException('Enter valid weights');
        await widget.store.edit('weight', widget.store.newId(),
            {'kg': kg, 'date': DateTime.now().toIso8601String()});
        await widget.store.edit('settings', 'weight-goal', {'kg': target});
      });
    value.dispose();
    goal.dispose();
  }
}
