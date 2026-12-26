import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:test/test.dart';

void main() {
  test('SupabaseEnvConfig rejects empty URL and service_role keys', () {
    expect(
      () => SupabaseEnvConfig.validated(
        url: '',
        publishableKey: 'sb_publishable_123',
      ),
      throwsFormatException,
    );
    expect(
      () => SupabaseEnvConfig.validated(
        url: 'https://example.supabase.co',
        publishableKey: 'sb_secret_forbidden',
      ),
      throwsFormatException,
    );

    final valid = SupabaseEnvConfig.validated(
      url: 'http://127.0.0.1:54321',
      publishableKey: 'sb_publishable_local_dev',
    );
    expect(valid.url, 'http://127.0.0.1:54321');
  });

  test('ClubSessionContext distinguishes coach roles from athletes', () {
    const athlete = ClubSessionContext(
      userId: 'u1',
      clubId: 'c1',
      role: ClubRole.athlete,
      assignedGroupIds: {'g1'},
    );
    const coach = ClubSessionContext(
      userId: 'u2',
      clubId: 'c1',
      role: ClubRole.groupCoach,
      assignedGroupIds: {'g1'},
    );
    expect(athlete.isCoachOrAbove, isFalse);
    expect(coach.isCoachOrAbove, isTrue);
  });
}
