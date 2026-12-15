import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../providers/auth_provider.dart';
import '../../theme/neurofit_theme.dart';
import '../../training/training_screen.dart';
import '../../training/training_store.dart';
import '../../widgets/bento_card.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime selected = DateTime.now();
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final uid = context.read<AuthProvider>().user?.id;
      if (uid == null) return;
      try {
        await context.read<TrainingStore>().initialize(uid);
      } catch (e) {
        if (mounted) setState(() => error = '$e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TrainingStore>();
    final auth = context.watch<AuthProvider>();
    final ready = store.ready && store.uid == auth.user?.id;
    final routines = ready
        ? store
            .rows('routine')
            .where((r) => r['weekday'] == selected.weekday)
            .toList()
        : <Map<String, dynamic>>[];
    final sessions = ready
        ? store.rows('session').where((s) {
            final date = DateTime.tryParse('${s['date']}')?.toLocal();
            return date != null &&
                date.year == selected.year &&
                date.month == selected.month &&
                date.day == selected.day;
          }).toList()
        : <Map<String, dynamic>>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Workout calendar')),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    BentoCard(
                        child: Row(children: [
                      IconButton(
                          onPressed: () => setState(() => selected =
                              selected.subtract(const Duration(days: 1))),
                          icon: const Icon(Icons.chevron_left)),
                      Expanded(
                          child: TextButton(
                              onPressed: () async {
                                final date = await showDatePicker(
                                    context: context,
                                    initialDate: selected,
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100));
                                if (date != null && context.mounted) {
                                  setState(() => selected = date);
                                }
                              },
                              child: Text(
                                  DateFormat('EEE, d MMM yyyy')
                                      .format(selected),
                                  textAlign: TextAlign.center))),
                      IconButton(
                          onPressed: () => setState(() =>
                              selected = selected.add(const Duration(days: 1))),
                          icon: const Icon(Icons.chevron_right)),
                    ])),
                    const SizedBox(height: 22),
                    if (error != null)
                      Text(error!,
                          style: const TextStyle(color: NeuroFitTokens.alert)),
                    if (!ready && error == null)
                      const LinearProgressIndicator(),
                    const Text('PLANNED ROUTINES', style: _label),
                    const SizedBox(height: 12),
                    if (ready && routines.isEmpty)
                      const BentoCard(
                          child: Text('No routine scheduled for this day.',
                              style: TextStyle(
                                  color: NeuroFitTokens.textSecondary))),
                    for (final routine in routines)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: BentoCard(
                              onTap: store.items(routine).isEmpty
                                  ? null
                                  : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => SessionScreen(
                                              routineId: routine['id']))),
                              child: Row(children: [
                                const Icon(Icons.fitness_center_outlined,
                                    color: NeuroFitTokens.cyan),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text('${routine['name']}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      Text(
                                          '${store.items(routine).length} exercises',
                                          style: const TextStyle(
                                              color:
                                                  NeuroFitTokens.textSecondary,
                                              fontSize: 12)),
                                    ])),
                                const Icon(Icons.chevron_right,
                                    color: NeuroFitTokens.cyan),
                              ]))),
                    TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.training),
                        child: const Text('Edit weekly plan')),
                    const SizedBox(height: 22),
                    const Text('RECORDED WORKOUTS', style: _label),
                    const SizedBox(height: 12),
                    if (ready && sessions.isEmpty)
                      const BentoCard(
                          child: Text('No recorded workouts on this date.',
                              style: TextStyle(
                                  color: NeuroFitTokens.textSecondary))),
                    for (final session in sessions)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: BentoCard(
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => SessionScreen(
                                          routineId: session['routineId'] ?? '',
                                          sessionId: session['id']))),
                              child: Row(children: [
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text('${session['name']}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      Text(
                                          session['finished'] == true
                                              ? 'Completed'
                                              : 'In progress',
                                          style: const TextStyle(
                                              color:
                                                  NeuroFitTokens.textSecondary,
                                              fontSize: 12)),
                                    ])),
                                const Icon(Icons.chevron_right,
                                    color: NeuroFitTokens.cyan),
                              ]))),
                  ]))),
    );
  }

  static const _label = TextStyle(
      color: NeuroFitTokens.textSecondary,
      fontSize: 11,
      letterSpacing: 1.2,
      fontWeight: FontWeight.w700);
}
