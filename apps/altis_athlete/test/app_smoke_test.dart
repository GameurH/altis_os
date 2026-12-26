import 'package:altis_athlete/app/di.dart';
import 'package:altis_athlete/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AltisAthleteApp mounts dark gym-floor shell cleanly', (
    tester,
  ) async {
    configureAthleteDependencies();
    await tester.pumpWidget(const AltisAthleteApp());
    await tester.pumpAndSettle();
    expect(find.text('ALTIS Athlete — Gym Floor'), findsOneWidget);
  });
}
