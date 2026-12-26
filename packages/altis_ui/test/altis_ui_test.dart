import 'package:altis_ui/altis_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('AltisMetricStepper enforces >=48dp tap targets and callbacks', (
    tester,
  ) async {
    var count = 100;
    await tester.pumpWidget(
      MaterialApp(
        theme: AltisTheme.dark(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => AltisMetricStepper(
              label: 'Load (kg)',
              valueText: '$count',
              onDecrement: () => setState(() => count -= 5),
              onIncrement: () => setState(() => count += 5),
            ),
          ),
        ),
      ),
    );

    final incSize = tester.getSize(find.byTooltip('Increase Load (kg)'));
    expect(incSize.width, greaterThanOrEqualTo(AltisTokens.minTapTarget));
    expect(incSize.height, greaterThanOrEqualTo(AltisTokens.minTapTarget));

    await tester.tap(find.byTooltip('Increase Load (kg)'));
    await tester.pump();
    expect(find.text('105'), findsOneWidget);
  });

  testWidgets('NonMedicalBoundaryBanner renders coaching safety copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AltisTheme.dark(),
        home: const Scaffold(body: NonMedicalBoundaryBanner()),
      ),
    );
    expect(find.textContaining('not medical advice'), findsOneWidget);
  });
}
