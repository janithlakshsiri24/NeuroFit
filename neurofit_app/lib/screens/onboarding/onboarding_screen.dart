import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/bento_card.dart';
import '../../widgets/wellness_disclaimer.dart';
import '../../services/privacy_service.dart';
import '../../providers/health_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  String _gender = 'male';
  String _ageGroup = '18-29';
  int _age = 24;
  double _heightCm = 175, _weightKg = 72;
  String _currentBodyShape = 'average';
  String _targetBodyShape = 'muscular';
  String _goal = 'muscle_gain';
  String _activityLevel = 'moderate';
  String _experience = 'intermediate';
  int _workoutDays = 4;
  bool _saving = false;
  bool _healthConsent = false;

  static const _titles = [
    'Build your profile',
    'Your age',
    'Your starting point',
    'Your goal',
    'Your measurements',
    'Daily activity',
    'Training rhythm',
  ];
  static const _subtitles = [
    'Help us tailor your training recommendations.',
    'Choose the range that fits you best.',
    'This helps set a realistic starting point.',
    'Choose the direction you want to train toward.',
    'Your measurements can be updated later.',
    'How active are you on a typical day?',
    'Set a schedule you can sustain.',
  ];

  Future<void> _finish() async {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null || _saving) return;
    setState(() => _saving = true);
    try {
      if (_healthConsent) {
        try {
          await PrivacyService().saveHealthConsent(user.id, true);
          if (mounted) {
            await context.read<HealthProvider>().setHealthDataConsent(true,
                userId: user.id, requestPermissions: false);
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'Health data consent could not be saved. You can enable it later in Privacy controls.'),
            ));
          }
        }
      }
      await auth.completeOnboarding(user.copyWith(
        age: _age,
        gender: _gender,
        heightCm: _heightCm,
        weightKg: _weightKg,
        fitnessGoal: _goal,
        workoutDaysPerWeek: _workoutDays,
        activityLevel: _activityLevel,
        experienceLevel: _experience,
        isOnboardingComplete: true,
      ));
      if (!mounted) return;
      if (auth.error == null) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(auth.error!)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not finish onboarding: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NeuroFitTokens.canvas,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(children: [
                  IconButton(
                      tooltip: 'Previous step',
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed:
                          _step == 0 ? null : () => setState(() => _step--),
                      icon: const Icon(Icons.arrow_back,
                          color: NeuroFitTokens.textPrimary)),
                  const Expanded(
                      child: Text('NEUROFIT',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w800,
                              color: NeuroFitTokens.textPrimary))),
                  SizedBox(
                      width: 48,
                      child: Text('${_step + 1}/7',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              color: NeuroFitTokens.textSecondary,
                              fontFeatures: [FontFeature.tabularFigures()]))),
                ])),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                        value: (_step + 1) / 7,
                        minHeight: 3,
                        color: NeuroFitTokens.cyan,
                        backgroundColor: NeuroFitTokens.elevated))),
            Expanded(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
                    children: [
                  Text(_titles[_step],
                      style: const TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w700,
                          color: NeuroFitTokens.textPrimary)),
                  const SizedBox(height: 8),
                  Text(_subtitles[_step],
                      style: const TextStyle(
                          color: NeuroFitTokens.textSecondary, height: 1.5)),
                  const SizedBox(height: 26),
                  _content(),
                ])),
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving
                          ? null
                          : _step == 6
                              ? _finish
                              : () => setState(() => _step++),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: NeuroFitTokens.canvas))
                          : Text(_step == 6 ? 'Create my plan' : 'Continue'),
                    ))),
          ]),
        ))),
      );

  Widget _content() => switch (_step) {
        0 => _choices([
            ('male', 'Male', 'Training profile'),
            ('female', 'Female', 'Training profile'),
          ], _gender, (value) => setState(() => _gender = value)),
        1 => _choices(
              [
                ('18-29', '18–29', 'Young adult'),
                ('30-39', '30–39', 'Adult'),
                ('40-49', '40–49', 'Adult'),
                ('50+', '50+', 'Older adult'),
              ],
              _ageGroup,
              (value) => setState(() {
                    _ageGroup = value;
                    _age = switch (value) {
                      '18-29' => 24,
                      '30-39' => 35,
                      '40-49' => 45,
                      _ => 55
                    };
                  })),
        2 => _choices([
            ('slim', 'Slim', 'Current build'),
            ('average', 'Average', 'Current build'),
            ('muscular', 'Muscular', 'Current build'),
            ('bodybuilding', 'Bodybuilding', 'Current build'),
          ], _currentBodyShape,
              (value) => setState(() => _currentBodyShape = value)),
        3 => _choices(
              [
                ('slim', 'Lose weight', 'Build a leaner body'),
                ('muscular', 'Build muscle', 'Increase strength and size'),
                ('bodybuilding', 'Bodybuilding', 'Train for hypertrophy'),
              ],
              _targetBodyShape,
              (value) => setState(() {
                    _targetBodyShape = value;
                    _goal = value == 'slim' ? 'weight_loss' : 'muscle_gain';
                  })),
        4 => Column(children: [
            _measure('HEIGHT', '${_heightCm.round()} cm', _heightCm, 130, 220,
                (v) => setState(() => _heightCm = v)),
            const SizedBox(height: 12),
            _measure('WEIGHT', '${_weightKg.round()} kg', _weightKg, 40, 160,
                (v) => setState(() => _weightKg = v)),
          ]),
        5 => _choices([
            ('sedentary', 'Sedentary', 'Mostly seated'),
            ('light', 'Lightly active', 'Regular walking'),
            ('moderate', 'Moderately active', 'Exercise several days per week'),
            ('active', 'Very active', 'Frequent strenuous activity'),
          ], _activityLevel, (value) => setState(() => _activityLevel = value)),
        _ => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _MicroLabel('WORKOUT DAYS PER WEEK'),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var day = 2; day <= 7; day++)
                _DayChip(
                    day: day,
                    selected: day == _workoutDays,
                    onTap: () => setState(() => _workoutDays = day))
            ]),
            const SizedBox(height: 24),
            const WellnessDisclaimer(),
            CheckboxListTile(
              value: _healthConsent,
              onChanged: (value) =>
                  setState(() => _healthConsent = value ?? false),
              title: const Text('Use Health Connect data for readiness'),
              subtitle: const Text(
                  'Optional. You can change this in Privacy controls.'),
            ),
            const _MicroLabel('EXPERIENCE LEVEL'),
            const SizedBox(height: 10),
            _choices([
              ('beginner', 'Beginner', 'Less than one year'),
              ('intermediate', 'Intermediate', 'One to three years'),
              ('advanced', 'Advanced', 'Three years or more'),
            ], _experience, (value) => setState(() => _experience = value)),
          ]),
      };

  Widget _choices(List<(String, String, String)> options, String selected,
          ValueChanged<String> onSelect) =>
      Column(children: [
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BentoCard(
                onTap: () => onSelect(option.$1),
                glowColor: option.$1 == selected ? NeuroFitTokens.cyan : null,
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(option.$2,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(option.$3,
                            style: const TextStyle(
                                fontSize: 12,
                                color: NeuroFitTokens.textSecondary)),
                      ])),
                  Icon(
                      option.$1 == selected
                          ? Icons.check_circle_outline
                          : Icons.circle_outlined,
                      color: option.$1 == selected
                          ? NeuroFitTokens.cyan
                          : NeuroFitTokens.textMuted),
                ])),
          ),
      ]);

  Widget _measure(String label, String value, double number, double min,
          double max, ValueChanged<double> onChange) =>
      BentoCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 4),
          Row(children: [
            Expanded(child: _MicroLabel(label)),
            Text(value,
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: NeuroFitTokens.cyan,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ]),
          const SizedBox(height: 12),
          Slider(
              value: number,
              min: min,
              max: max,
              onChanged: onChange,
              activeColor: NeuroFitTokens.cyan,
              inactiveColor: NeuroFitTokens.elevated),
        ]),
      );
}

class _MicroLabel extends StatelessWidget {
  const _MicroLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
          color: NeuroFitTokens.textSecondary));
}

class _DayChip extends StatelessWidget {
  const _DayChip(
      {required this.day, required this.selected, required this.onTap});
  final int day;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 48,
      height: 48,
      child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor:
                  selected ? NeuroFitTokens.cyan : NeuroFitTokens.card,
              foregroundColor:
                  selected ? NeuroFitTokens.canvas : NeuroFitTokens.textPrimary,
              side: BorderSide(
                  color: selected
                      ? NeuroFitTokens.cyan
                      : NeuroFitTokens.borderTop),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
          child: Text('$day',
              style: const TextStyle(fontWeight: FontWeight.w800))));
}
