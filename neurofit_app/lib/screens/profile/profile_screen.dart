import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/health_provider.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/bento_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  static const _goalLabels = {
    'weight_loss': 'Weight loss',
    'muscle_gain': 'Muscle gain',
    'general_fitness': 'General fitness',
    'endurance': 'Endurance',
    'flexibility': 'Flexibility',
  };

  Future<void> _editMetric(BuildContext context, UserProfile user, String label,
      String unit, UserProfile Function(double) update) async {
    final controller = TextEditingController();
    try {
      final value = await showModalBottomSheet<double>(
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
                    Text('Edit $label',
                        style: const TextStyle(
                            fontSize: 21, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 16),
                    TextField(
                        controller: controller,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        autofocus: true,
                        decoration: InputDecoration(
                            labelText: label, suffixText: unit)),
                    const SizedBox(height: 18),
                    SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: () {
                              final parsed =
                                  double.tryParse(controller.text.trim());
                              if (parsed != null && parsed > 0) {
                                Navigator.pop(sheet, parsed);
                              }
                            },
                            child: const Text('Save'))),
                  ])));
      if (value == null || !context.mounted) return;
      await context.read<AuthProvider>().updateProfile(update(value));
      if (context.mounted && context.read<AuthProvider>().error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.read<AuthProvider>().error!)));
      }
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final health = context.watch<HealthProvider>();
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [
        IconButton(
            tooltip: 'Account security',
            onPressed: () => Navigator.pushNamed(context, '/account-security'),
            icon: const Icon(Icons.security_outlined)),
      ]),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    BentoCard(
                        glowColor: NeuroFitTokens.cyan,
                        child: Column(children: [
                          Row(children: [
                            CircleAvatar(
                                radius: 27,
                                backgroundColor: NeuroFitTokens.cyan,
                                child: Text(
                                    (user?.displayName.isNotEmpty ?? false)
                                        ? user!.displayName[0].toUpperCase()
                                        : 'N',
                                    style: const TextStyle(
                                        color: NeuroFitUiTokens.ink,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800))),
                            const SizedBox(width: 14),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(user?.displayName ?? 'Athlete',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700)),
                                  Text(user?.email ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: NeuroFitTokens.textSecondary,
                                          fontSize: 12)),
                                ])),
                          ]),
                          const SizedBox(height: 16),
                          SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                  onPressed: () => Navigator.pushNamed(
                                      context, '/onboarding'),
                                  child:
                                      const Text('Update training profile'))),
                        ])),
                    const SizedBox(height: 24),
                    const _SectionLabel('BODY METRICS'),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                          child: _Metric(
                              label: 'HEIGHT',
                              value: user == null
                                  ? '—'
                                  : '${user.heightCm.round()} cm',
                              onTap: user == null
                                  ? null
                                  : () => _editMetric(
                                      context,
                                      user,
                                      'Height',
                                      'cm',
                                      (v) => user.copyWith(heightCm: v)))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _Metric(
                              label: 'WEIGHT',
                              value: user == null
                                  ? '—'
                                  : '${user.weightKg.round()} kg',
                              onTap: user == null
                                  ? null
                                  : () => _editMetric(
                                      context,
                                      user,
                                      'Weight',
                                      'kg',
                                      (v) => user.copyWith(weightKg: v)))),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                          child: _Metric(
                              label: 'AGE',
                              value: user == null ? '—' : '${user.age} years',
                              onTap: user == null
                                  ? null
                                  : () => _editMetric(
                                      context,
                                      user,
                                      'Age',
                                      'years',
                                      (v) => user.copyWith(age: v.round())))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _Metric(
                              label: 'GOAL',
                              value: _goalLabels[user?.fitnessGoal] ??
                                  'Choose goal',
                              onTap: () =>
                                  Navigator.pushNamed(context, '/goals'))),
                    ]),
                    const SizedBox(height: 24),
                    const _SectionLabel('TRAINING PROFILE'),
                    const SizedBox(height: 12),
                    BentoCard(
                        child: Column(children: [
                      _Detail(
                          label: 'Activity', value: user?.activityLevel ?? '—'),
                      const Divider(color: NeuroFitTokens.borderTop),
                      _Detail(
                          label: 'Experience',
                          value: user?.experienceLevel ?? '—'),
                      const Divider(color: NeuroFitTokens.borderTop),
                      _Detail(
                          label: 'Workout target',
                          value:
                              '${user?.workoutDaysPerWeek ?? 0} days / week'),
                    ])),
                    const SizedBox(height: 24),
                    const _SectionLabel('HEALTH & ACCOUNT'),
                    const SizedBox(height: 12),
                    BentoCard(
                        child: Column(children: [
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Health Connect sync'),
                          subtitle: Text(
                              health.syncEnabled
                                  ? health.connectionStatus
                                  : 'Sync is off',
                              style: const TextStyle(
                                  color: NeuroFitTokens.textSecondary,
                                  fontSize: 12)),
                          value: health.syncEnabled,
                          onChanged: (enabled) async {
                            if (enabled && !health.hasHealthDataConsent) {
                              await Navigator.pushNamed(context, '/privacy');
                              return;
                            }
                            await health.setSyncEnabled(enabled);
                          }),
                      const Divider(color: NeuroFitTokens.borderTop),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Privacy & data'),
                          subtitle: const Text('Consent, export, and deletion'),
                          trailing: const Icon(Icons.chevron_right,
                              color: NeuroFitTokens.cyan),
                          onTap: () =>
                              Navigator.pushNamed(context, '/privacy')),
                      const Divider(color: NeuroFitTokens.borderTop),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Account security'),
                          trailing: const Icon(Icons.chevron_right,
                              color: NeuroFitTokens.cyan),
                          onTap: () => Navigator.pushNamed(
                              context, '/account-security')),
                    ])),
                    const SizedBox(height: 24),
                    const _SectionLabel('EXPLORE'),
                    const SizedBox(height: 12),
                    const BentoCard(
                        child: Column(children: [
                      _RouteRow(label: 'Workout catalog', route: '/workout'),
                      Divider(color: NeuroFitTokens.borderTop),
                      _RouteRow(label: 'Workout calendar', route: '/calendar'),
                      Divider(color: NeuroFitTokens.borderTop),
                      _RouteRow(label: 'AI coach', route: '/ai-coach'),
                      Divider(color: NeuroFitTokens.borderTop),
                      _RouteRow(label: 'Training tools', route: '/training'),
                    ])),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                        onPressed: () async {
                          await context.read<AuthProvider>().signOut();
                          if (context.mounted) {
                            Navigator.pushNamedAndRemoveUntil(
                                context, '/login', (_) => false);
                          }
                        },
                        icon: const Icon(Icons.logout_outlined),
                        label: const Text('Sign out'),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 52),
                            foregroundColor: NeuroFitTokens.alert,
                            side:
                                const BorderSide(color: NeuroFitTokens.alert))),
                  ]))),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: NeuroFitTokens.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2));
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.onTap});
  final String label, value;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => BentoCard(
      onTap: onTap,
      child: SizedBox(
          height: 88,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    color: NeuroFitTokens.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2)),
            const Spacer(),
            Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ])));
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => SizedBox(
      height: 48,
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: const TextStyle(color: NeuroFitTokens.textSecondary))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ]));
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.label, required this.route});
  final String label, route;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        trailing: const Icon(Icons.chevron_right, color: NeuroFitTokens.cyan),
        onTap: () => Navigator.pushNamed(context, route),
      );
}
