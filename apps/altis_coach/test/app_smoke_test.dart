import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_coach/app/di.dart';
import 'package:altis_coach/main.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await coachDi.reset();
  });

  tearDown(() async {
    await coachDi.reset();
  });

  test('configureCoachDependencies fails fast without Supabase env', () {
    expect(configureCoachDependencies, throwsFormatException);
  });

  testWidgets('AltisCoachApp mounts Coach Studio shell cleanly', (
    tester,
  ) async {
    configureCoachDependencies(
      envConfig: SupabaseEnvConfig.validated(
        url: 'http://127.0.0.1:54321',
        publishableKey: 'sb_publishable_local_test',
      ),
    );
    expect(coachDi.isRegistered<AuthSessionController>(), isTrue);
    expect(coachDi.isRegistered<ClubWorkspaceController>(), isTrue);
    expect(coachDi.isRegistered<ExerciseLibraryController>(), isTrue);
    expect(coachDi.isRegistered<ProgramBuilderController>(), isTrue);
    expect(coachDi.isRegistered<ProgramPublishGateway>(), isTrue);

    await tester.pumpWidget(const AltisCoachApp());
    await tester.pumpAndSettle();
    expect(find.text('ALTIS Coach Studio'), findsOneWidget);
  });
}
