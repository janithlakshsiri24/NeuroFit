import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/screens/auth/widgets/auth_layout.dart';
import 'package:neurofit_app/screens/auth/widgets/auth_widgets.dart';
import 'package:neurofit_app/theme/neurofit_theme.dart';

void main() {
  testWidgets('auth layout keeps email and social actions reachable', (tester) async {
    var googleTapped = false;
    final email = TextEditingController();
    addTearDown(email.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: NeuroFitDesignTheme.dark,
      home: AuthLayout(
        title: 'Welcome back',
        subtitle: 'Sign in to NeuroFit',
        form: AuthTextField(controller: email, label: 'Email Address'),
        primaryAction: AuthPrimaryButton(label: 'Sign In', onPressed: () {}),
        onGoogleSignIn: () => googleTapped = true,
      ),
    ));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    expect(googleTapped, isTrue);
  });
}
