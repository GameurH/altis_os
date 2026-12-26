import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:test/test.dart';

String _fakeJwt(Map<String, Object?> payload) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final body = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  return '$header.$body.sig';
}

final class _FakeHttpTransport implements SupabaseHttpTransport {
  _FakeHttpTransport(this._handler);

  final Future<HttpResponseData> Function({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  })
  _handler;

  final List<
    ({String method, Uri uri, Map<String, String> headers, String? body})
  >
  requests = [];

  @override
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) {
    requests.add((method: method, uri: uri, headers: headers, body: body));
    return _handler(method: method, uri: uri, headers: headers, body: body);
  }
}

void main() {
  group('SupabaseEnvConfig', () {
    test(
      'rejects invalid URLs, empty keys, secret keys, and service_role JWTs',
      () {
        expect(
          () => SupabaseEnvConfig.validated(
            url: '',
            publishableKey: 'sb_publishable_123',
          ),
          throwsFormatException,
        );
        expect(
          () => SupabaseEnvConfig.validated(
            url: 'ftp://example.supabase.co',
            publishableKey: 'sb_publishable_123',
          ),
          throwsFormatException,
        );
        expect(
          () => SupabaseEnvConfig.validated(
            url: 'https://example.supabase.co/ path',
            publishableKey: 'sb_publishable_123',
          ),
          throwsFormatException,
        );
        expect(
          () => SupabaseEnvConfig.validated(
            url: 'https://example.supabase.co',
            publishableKey: '   ',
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
        expect(
          () => SupabaseEnvConfig.validated(
            url: 'https://example.supabase.co',
            publishableKey: _fakeJwt({'role': 'service_role', 'sub': 'x'}),
          ),
          throwsFormatException,
        );

        final validPublishable = SupabaseEnvConfig.validated(
          url: 'http://127.0.0.1:54321///',
          publishableKey: 'sb_publishable_local_dev',
        );
        expect(validPublishable.url, 'http://127.0.0.1:54321');
        expect(
          validPublishable.restUri,
          Uri.parse('http://127.0.0.1:54321/rest/v1'),
        );
        expect(
          validPublishable.authUri,
          Uri.parse('http://127.0.0.1:54321/auth/v1'),
        );
        expect(
          validPublishable.functionUri('invite-member'),
          Uri.parse('http://127.0.0.1:54321/functions/v1/invite-member'),
        );

        final validAnonJwt = SupabaseEnvConfig.validated(
          url: 'https://example.supabase.co',
          publishableKey: _fakeJwt({'role': 'anon'}),
        );
        expect(validAnonJwt.url, 'https://example.supabase.co');
      },
    );
  });

  group('ClubSessionContext', () {
    test('distinguishes coach roles, admin permissions, and invite matrix', () {
      const owner = ClubSessionContext(
        userId: 'u-owner',
        clubId: 'c1',
        role: ClubRole.clubOwner,
        assignedGroupIds: {},
      );
      const head = ClubSessionContext(
        userId: 'u-head',
        clubId: 'c1',
        role: ClubRole.headCoach,
        assignedGroupIds: {'g1'},
      );
      const group = ClubSessionContext(
        userId: 'u-group',
        clubId: 'c1',
        role: ClubRole.groupCoach,
        assignedGroupIds: {'g1'},
      );
      const athlete = ClubSessionContext(
        userId: 'u-ath',
        clubId: 'c1',
        role: ClubRole.athlete,
        assignedGroupIds: {'g1'},
      );

      expect(owner.isCoachOrAbove, isTrue);
      expect(owner.isClubAdminOrHeadCoach, isTrue);
      expect(owner.canInviteRole(ClubRole.headCoach), isTrue);
      expect(owner.canInviteRole(ClubRole.clubOwner), isFalse);

      expect(head.isClubAdminOrHeadCoach, isTrue);
      expect(head.canInviteRole(ClubRole.groupCoach), isTrue);
      expect(head.canInviteRole(ClubRole.athlete), isTrue);
      expect(head.canInviteRole(ClubRole.headCoach), isFalse);

      expect(group.isCoachOrAbove, isTrue);
      expect(group.isClubAdminOrHeadCoach, isFalse);
      expect(group.canInviteRole(ClubRole.athlete), isFalse);

      expect(athlete.isCoachOrAbove, isFalse);
      expect(athlete.canInviteRole(ClubRole.athlete), isFalse);
    });

    test(
      'hydrates active club and isolates groups strictly by club & user',
      () {
        final result = ClubSessionContext.fromMembershipRows(
          userId: 'u1',
          clubMembershipRows: const [
            {
              'club_id': 'c-suspended',
              'user_id': 'u1',
              'role': 'club_owner',
              'status': 'suspended',
            },
            {
              'club_id': 'c1',
              'user_id': 'u1',
              'role': 'athlete',
              'status': 'active',
            },
            {
              'club_id': 'c2',
              'user_id': 'u1',
              'role': 'group_coach',
              'status': 'active',
            },
          ],
          groupMembershipRows: const [
            {
              'club_id': 'c1',
              'group_id': 'g1',
              'user_id': 'u1',
              'group_role': 'athlete',
              'assigned_tier': 'rx',
            },
            {
              'club_id': 'c2',
              'group_id': 'g-other',
              'user_id': 'u1',
              'group_role': 'coach',
              'assigned_tier': 'performance',
            },
            {
              'club_id': 'c1',
              'group_id': 'g-other-user',
              'user_id': 'u2',
              'group_role': 'athlete',
              'assigned_tier': 'foundations',
            },
          ],
          preferredClubId: 'c1',
        );

        final ctx = (result as Ok<ClubSessionContext>).value;
        expect(ctx.clubId, 'c1');
        expect(ctx.role, ClubRole.athlete);
        expect(ctx.assignedGroupIds, {'g1'});
        expect(ctx.groupRoles['g1'], GroupRole.athlete);
        expect(ctx.groupTiers['g1'], ScalingTier.rx);

        final missingPreferred = ClubSessionContext.fromMembershipRows(
          userId: 'u1',
          clubMembershipRows: const [
            {
              'club_id': 'c-suspended',
              'user_id': 'u1',
              'role': 'athlete',
              'status': 'suspended',
            },
          ],
          groupMembershipRows: const [],
        );
        expect(missingPreferred, isA<Err<ClubSessionContext>>());
        expect(
          (missingPreferred as Err<ClubSessionContext>).failure,
          isA<AuthorizationFailure>(),
        );
      },
    );
  });

  group('SupabaseAuthRepository, ClubInviteGateway & AuthSessionController', () {
    final config = SupabaseEnvConfig.validated(
      url: 'http://127.0.0.1:54321',
      publishableKey: 'sb_publishable_local_dev',
    );
    const athleteTokens = AuthTokens(
      accessToken: 'jwt-athlete',
      userId: 'u-ath',
      email: 'athlete@altis.test',
    );

    test(
      'creates invite, redeems once, hydrates session, and signs out',
      () async {
        final emitted = <AuthSessionState>[];
        final transport = _FakeHttpTransport(({
          required method,
          required uri,
          required headers,
          body,
        }) async {
          if (uri.path.endsWith('/functions/v1/invite-member')) {
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode({
                'invite_id': 'inv-1',
                'club_id': 'c1',
                'group_id': 'g1',
                'email': 'athlete@altis.test',
                'role': 'athlete',
                'invite_token': 'tok-once',
                'expires_at': '2026-12-30T00:00:00Z',
              }),
            );
          }
          if (uri.path.endsWith('/functions/v1/accept-invite')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode({
                'club_id': 'c1',
                'role': 'athlete',
                'group_id': 'g1',
                'group_role': 'athlete',
                'assigned_tier': 'performance',
              }),
            );
          }
          if (uri.path.endsWith('/rest/v1/club_memberships')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode([
                {
                  'club_id': 'c1',
                  'user_id': 'u-ath',
                  'role': 'athlete',
                  'status': 'active',
                },
              ]),
            );
          }
          if (uri.path.endsWith('/rest/v1/group_memberships')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode([
                {
                  'club_id': 'c1',
                  'group_id': 'g1',
                  'user_id': 'u-ath',
                  'group_role': 'athlete',
                  'assigned_tier': 'performance',
                },
              ]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final repo = SupabaseAuthRepository(
          config: config,
          transport: transport,
          initialSession: athleteTokens,
        );
        final gateway = SupabaseClubInviteGateway(
          config: config,
          transport: transport,
        );
        final controller = AuthSessionController(
          repository: repo,
          inviteGateway: gateway,
        );
        final sub = controller.states.listen(emitted.add);

        final created = await gateway.createInvite(
          accessToken: 'jwt-coach',
          clubId: 'c1',
          email: 'athlete@altis.test',
          role: ClubRole.athlete,
          groupId: 'g1',
        );
        final invite = (created as Ok<CreatedClubInvite>).value;
        expect(invite.inviteToken, 'tok-once');
        expect(invite.groupId, 'g1');

        final redeemed = await controller.acceptInviteAndHydrate(
          inviteToken: invite.inviteToken,
        );
        expect(redeemed, isA<Ok<AcceptedClubInvite>>());
        expect(controller.currentState, isA<AuthAuthenticated>());
        final authed = controller.currentState as AuthAuthenticated;
        expect(authed.context.clubId, 'c1');
        expect(authed.context.assignedGroupIds, {'g1'});

        await controller.signOut();
        await Future<void>.delayed(Duration.zero);
        expect(controller.currentState, isA<AuthUnauthenticated>());
        expect(emitted.first, isA<AuthHydrating>());
        expect(emitted.last, isA<AuthUnauthenticated>());

        await sub.cancel();
        await controller.dispose();
      },
    );

    test(
      'maps expired (410), replayed (409), and unauthorized (403) invites',
      () async {
        var nextStatus = 410;
        var nextBody = '{"error":"Invite has expired","code":"INVITE_EXPIRED"}';
        final transport = _FakeHttpTransport(
          ({required method, required uri, required headers, body}) async =>
              HttpResponseData(statusCode: nextStatus, body: nextBody),
        );

        final repo = SupabaseAuthRepository(
          config: config,
          transport: transport,
          initialSession: athleteTokens,
        );
        final gateway = SupabaseClubInviteGateway(
          config: config,
          transport: transport,
        );
        final controller = AuthSessionController(
          repository: repo,
          inviteGateway: gateway,
        );

        final expired = await controller.acceptInviteAndHydrate(
          inviteToken: 'tok-expired',
        );
        final expiredErr = (expired as Err<AcceptedClubInvite>).failure;
        expect(expiredErr, isA<ConflictFailure>());
        expect(expiredErr.code, 'INVITE_EXPIRED');
        expect(controller.currentState, isA<AuthUnauthenticated>());

        nextStatus = 409;
        nextBody =
            '{"error":"Invite has already been used","code":"INVITE_ALREADY_USED"}';
        final replayed = await controller.acceptInviteAndHydrate(
          inviteToken: 'tok-replayed',
        );
        final replayedErr = (replayed as Err<AcceptedClubInvite>).failure;
        expect(replayedErr, isA<ConflictFailure>());
        expect(replayedErr.code, 'INVITE_ALREADY_USED');
        expect(controller.currentState, isA<AuthUnauthenticated>());

        nextStatus = 403;
        nextBody = '{"error":"Forbidden"}';
        final denied = await gateway.createInvite(
          accessToken: 'jwt-athlete',
          clubId: 'c1',
          email: 'x@altis.test',
          role: ClubRole.athlete,
        );
        expect(
          (denied as Err<CreatedClubInvite>).failure,
          isA<AuthorizationFailure>(),
        );

        await controller.dispose();
      },
    );

    test(
      'signInWithPassword authenticates, parses expires_at, maps 400, and clears session on hydration failure',
      () async {
        var authStatus = 200;
        var authBody = jsonEncode({
          'access_token': 'jwt-live',
          'expires_at': 1798323000,
          'user': {'id': 'u-coach', 'email': 'coach@altis.club'},
        });
        var membershipsStatus = 200;
        var membershipsBody = jsonEncode([
          {
            'club_id': 'c1',
            'user_id': 'u-coach',
            'role': 'club_owner',
            'status': 'active',
          },
        ]);

        final transport = _FakeHttpTransport(({
          required method,
          required uri,
          required headers,
          body,
        }) async {
          if (uri.path.endsWith('/auth/v1/token') &&
              uri.queryParameters['grant_type'] == 'password') {
            return HttpResponseData(statusCode: authStatus, body: authBody);
          }
          if (uri.path.endsWith('/rest/v1/club_memberships')) {
            return HttpResponseData(
              statusCode: membershipsStatus,
              body: membershipsBody,
            );
          }
          if (uri.path.endsWith('/rest/v1/group_memberships')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode([
                {
                  'club_id': 'c1',
                  'group_id': 'g1',
                  'user_id': 'u-coach',
                  'group_role': 'coach',
                  'assigned_tier': 'rx',
                },
              ]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final repo = SupabaseAuthRepository(
          config: config,
          transport: transport,
        );
        final gateway = SupabaseClubInviteGateway(
          config: config,
          transport: transport,
        );
        final controller = AuthSessionController(
          repository: repo,
          inviteGateway: gateway,
        );

        // 1. Success path
        final ok = await controller.signInWithPassword(
          email: '  coach@altis.club  ',
          password: 'ValidPassword!',
        );
        expect(ok, isA<Ok<ClubSessionContext>>());
        final authed = controller.currentState as AuthAuthenticated;
        expect(authed.session.accessToken, 'jwt-live');
        expect(authed.session.email, 'coach@altis.club');
        expect(
          authed.session.expiresAt,
          DateTime.fromMillisecondsSinceEpoch(1798323000 * 1000, isUtc: true),
        );
        expect(authed.context.role, ClubRole.clubOwner);

        // 2. Invalid credentials (400 with GoTrue error_description)
        await controller.signOut();
        authStatus = 400;
        authBody = jsonEncode({
          'error': 'invalid_grant',
          'error_description': 'Invalid login credentials',
        });
        final bad = await controller.signInWithPassword(
          email: 'coach@altis.club',
          password: 'wrong',
        );
        final badFailure = (bad as Err<ClubSessionContext>).failure;
        expect(badFailure, isA<AuthorizationFailure>());
        expect(badFailure.code, 'INVALID_CREDENTIALS');
        expect(badFailure.message, 'Invalid login credentials');
        expect(controller.currentState, isA<AuthFailureState>());
        expect(repo.currentSession(), isNull);

        // 3. Hydration failure clears session via signOut()
        authStatus = 200;
        authBody = jsonEncode({
          'access_token': 'jwt-no-club',
          'expires_in': 3600,
          'user': {'id': 'u-coach', 'email': 'coach@altis.club'},
        });
        membershipsStatus = 200;
        membershipsBody = '[]';
        final noClub = await controller.signInWithPassword(
          email: 'coach@altis.club',
          password: 'ValidPassword!',
        );
        expect(noClub, isA<Err<ClubSessionContext>>());
        expect(
          (noClub as Err<ClubSessionContext>).failure.code,
          'NO_ACTIVE_CLUB',
        );
        expect(controller.currentState, isA<AuthFailureState>());
        expect(repo.currentSession(), isNull);

        await controller.dispose();
      },
    );
  });
}
