import 'package:altis_coach/app/di.dart';
import 'package:altis_coach/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AltisCoachApp mounts Coach Studio shell cleanly', (
    tester,
  ) async {
    configureCoachDependencies();
    await tester.pumpWidget(const AltisCoachApp());
    await tester.pumpAndSettle();
    expect(find.text('ALTIS Coach Studio'), findsOneWidget);
  });
}
