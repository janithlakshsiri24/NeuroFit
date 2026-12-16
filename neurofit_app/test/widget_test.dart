import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/screens/onboarding/onboarding_screen.dart';
import 'package:neurofit_app/theme/neurofit_theme.dart';

void main() {
  testWidgets('onboarding shows optional consent and wellness notice before completion',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: NeuroFitDesignTheme.dark,
      home: const OnboardingScreen(),
    ));
    for (var step = 0; step < 6; step++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('not medical advice'), findsOneWidget);
    expect(find.text('Use Health Connect data for readiness'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse);
  });
}
