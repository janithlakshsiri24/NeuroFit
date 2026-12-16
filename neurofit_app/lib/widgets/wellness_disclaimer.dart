import 'package:flutter/material.dart';

class WellnessDisclaimer extends StatelessWidget {
  const WellnessDisclaimer({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'NeuroFit provides general wellness guidance, not medical advice or a diagnosis. Stop exercising if you feel unwell and consult a qualified clinician when needed.',
          style: TextStyle(fontSize: 12, height: 1.4),
        ),
      );
}
