import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/theme/neurofit_theme.dart';
import 'package:neurofit_app/widgets/design_system_components.dart';

void main() {
  testWidgets('filter chips meet 44px target and expose selected semantics',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: UiChip(label: 'Sessions', selected: true),
        ),
      ),
    ));

    final chip = find.byType(UiChip);
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(44));
    expect(NeuroFitUiSpace.chipHeight, greaterThanOrEqualTo(44));
    final chipSemantics = tester.getSemantics(chip);
    expect(chipSemantics.label, 'Sessions');
    expect(chipSemantics.getSemanticsData().flagsCollection.isButton, isTrue);
    expect(chipSemantics.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue);
  });

  testWidgets('icon-only controls expose a label and 44px target',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: UiIconButton(
            icon: Icons.security,
            label: 'Account security',
            onPressed: () {},
          ),
        ),
      ),
    ));

    final button = find.byType(UiIconButton);
    expect(tester.getSize(button).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
    expect(find.byTooltip('Account security'), findsOneWidget);
    final buttonSemantics = tester.getSemantics(button);
    expect(buttonSemantics.label, 'Account security');
    expect(buttonSemantics.getSemanticsData().flagsCollection.isButton, isTrue);
  });
}
