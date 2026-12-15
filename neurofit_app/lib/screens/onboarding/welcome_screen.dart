import 'package:flutter/material.dart';

import '../../config/routes.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/bento_card.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NeuroFitTokens.canvas,
        body: SafeArea(
            child: SingleChildScrollView(
                child: Center(
                    child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              gradient: NeuroFitTokens.dataGradient,
                              borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.monitor_heart_outlined,
                              color: NeuroFitTokens.canvas)),
                      const SizedBox(width: 10),
                      const Expanded(
                          child: Text('NeuroFit',
                              style: TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w800))),
                      TextButton(
                          onPressed: () => Navigator.pushReplacementNamed(
                              context, AppRoutes.login),
                          child: const Text('Sign in')),
                    ]),
                    const SizedBox(height: 20),
                    const Text('TRAIN WITH INTELLIGENCE',
                        style: TextStyle(
                            color: NeuroFitTokens.cyan,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2)),
                    const SizedBox(height: 12),
                    const Text('Know your body.\nOwn your progress.',
                        style: TextStyle(
                            color: NeuroFitTokens.textPrimary,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            height: 1.08)),
                    const SizedBox(height: 14),
                    const Text(
                        'Readiness, adaptive workouts and real-time form coaching in one place.',
                        style: TextStyle(
                            color: NeuroFitTokens.textSecondary,
                            fontSize: 16,
                            height: 1.5)),
                    const SizedBox(height: 20),
                    const Row(children: [
                      Expanded(
                          child: BentoCard(
                              child: _Feature(
                                  icon: Icons.monitor_heart_outlined,
                                  title: 'Readiness',
                                  detail: 'Train with your recovery'))),
                      SizedBox(width: 12),
                      Expanded(
                          child: BentoCard(
                              child: _Feature(
                                  icon: Icons.center_focus_strong_outlined,
                                  title: 'Form coach',
                                  detail: 'Move with confidence'))),
                    ]),
                    const SizedBox(height: 16),
                    SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: () => Navigator.pushReplacementNamed(
                                context, AppRoutes.register),
                            child: const Text('Get started'))),
                    const SizedBox(height: 8),
                    Center(
                        child: TextButton(
                            onPressed: () => Navigator.pushReplacementNamed(
                                context, AppRoutes.login),
                            child: const Text('Already a member? Sign in'))),
                    const SizedBox(height: 24),
                  ])),
        )))),
      );
}

class _Feature extends StatelessWidget {
  const _Feature(
      {required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title, detail;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: NeuroFitTokens.cyan, size: 23),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(detail,
            maxLines: 2,
            style: const TextStyle(
                color: NeuroFitTokens.textSecondary, fontSize: 11)),
      ]);
}
