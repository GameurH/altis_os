import 'package:altis_athlete/app/di.dart';
import 'package:altis_athlete/main.dart';
import 'package:altis_auth/altis_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await athleteDi.reset();
  });

  tearDown(() async {
    await athleteDi.reset();
  });

  test('configureAthleteDependencies fails fast without Supabase env', () {
    expect(configureAthleteDependencies, throwsFormatException);
  });

  testWidgets('AltisAthleteApp mounts dark gym-floor shell cleanly', (
    tester,
  ) async {
    configureAthleteDependencies(
      envConfig: SupabaseEnvConfig.validated(
        url: 'http://127.0.0.1:54321',
        publishableKey: 'sb_publishable_local_test',
      ),
    );
    expect(athleteDi.isRegistered<AuthSessionController>(), isTrue);

    await tester.pumpWidget(const AltisAthleteApp());
    await tester.pumpAndSettle();
    expect(find.text('ALTIS Athlete — Gym Floor'), findsOneWidget);
  });
}
