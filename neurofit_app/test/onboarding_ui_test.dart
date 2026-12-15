import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/screens/onboarding/onboarding_screen.dart';
import 'package:neurofit_app/screens/onboarding/welcome_screen.dart';
import 'package:neurofit_app/theme/neurofit_theme.dart';

void main() {
  testWidgets('onboarding choices and progress work on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: NeuroFitDesignTheme.dark,
      home: const OnboardingScreen()));
    expect(find.text('Build your profile'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your age'), findsOneWidget);
    await tester.tap(find.text('30–39'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your starting point'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('welcome offers registration and sign in', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: NeuroFitDesignTheme.dark,
      home: const WelcomeScreen(), routes: {
        '/register': (_) => const Scaffold(body: Text('Registration destination')),
        '/login': (_) => const Scaffold(body: Text('Login destination')),
      }));
    expect(find.text('Get started'), findsOneWidget);
    await tester.ensureVisible(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Registration destination'), findsOneWidget);
  });
}
