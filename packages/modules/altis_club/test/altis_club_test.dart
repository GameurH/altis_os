import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_core/altis_core.dart';
import 'package:test/test.dart';

const String _clubId = '01940000-0000-7000-8000-000000000001';
const String _otherClubId = '01940000-0000-7000-8000-000000000099';
const String _groupA = '01940000-0000-7000-8000-000000000101';
const String _groupB = '01940000-0000-7000-8000-000000000102';
const String _athleteId = '01940000-0000-7000-8000-000000000301';
const String _coachId = '01940000-0000-7000-8000-000000000302';
const String _globalExerciseId = '01940000-0000-7000-8000-000000001001';
const String _clubExerciseId = '01940000-0000-7000-8000-000000001101';
const String _otherExerciseId = '01940000-0000-7000-8000-000000001999';

final class _RecordedRequest {
  const _RecordedRequest({
    required this.method,
    required this.uri,
    required this.headers,
    this.body,
  });

  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final String? body;
}

final class _FakeHttpTransport implements SupabaseHttpTransport {
  _FakeHttpTransport(this._handler);

  final HttpResponseData Function(_RecordedRequest request) _handler;
  final List<_RecordedRequest> requests = <_RecordedRequest>[];

  @override
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) async {
    final req = _RecordedRequest(
      method: method,
      uri: uri,
      headers: headers,
      body: body,
    );
    requests.add(req);
    return _handler(req);
  }
}

final class _FakeInviteGateway implements ClubInviteGateway {
  int createCalls = 0;

  @override
  Future<Result<CreatedClubInvite>> createInvite({
    required String accessToken,
    required String clubId,
    required String email,
    required ClubRole role,
    String? groupId,
    int expiresInHours = 72,
  }) async {
    createCalls++;
    return Ok<CreatedClubInvite>(
      CreatedClubInvite(
        inviteId: 'inv-1',
        clubId: clubId,
        groupId: groupId,
        email: email,
        role: role,
        inviteToken: 'tok-secret',
        expiresAt: DateTime.utc(2026, 12, 30),
      ),
    );
  }

  @override
  Future<Result<AcceptedClubInvite>> acceptInvite({
    required String accessToken,
    required String inviteToken,
  }) => throw UnimplementedError();
}

SupabaseEnvConfig _testConfig() => SupabaseEnvConfig.validated(
  url: 'https://example.supabase.co',
  publishableKey: 'sb_publishable_test_key',
);

Map<String, Object?> _clubRow() => <String, Object?>{
  'id': _clubId,
  'slug': 'apex-hybrid',
  'name': 'Apex Hybrid Athletic Club',
  'discipline_profile': 'multi_discipline_sc_hybrid',
  'default_unit': 'kg',
  'settings': <String, Object?>{
    'schema_v': 1,
    'rounding_kg': 2.5,
    'rounding_lb': 5.0,
  },
  'updated_at': '2026-12-26T12:00:00Z',
};

Map<String, Object?> _groupRow({
  required String id,
  required String name,
  bool isArchived = false,
}) => <String, Object?>{
  'id': id,
  'club_id': _clubId,
  'name': name,
  'discipline_tag': 'hybrid',
  'tier_schema': <String, Object?>{
    'schema_v': 1,
    'tiers': <String>['rx', 'performance', 'foundations'],
  },
  'is_archived': isArchived,
  'updated_at': '2026-12-26T12:00:00Z',
};

Map<String, Object?> _memberRow({
  required String userId,
  String groupId = _groupA,
  String groupRole = 'athlete',
  String assignedTier = 'performance',
}) => <String, Object?>{
  'id': 'mem-$userId',
  'club_id': _clubId,
  'group_id': groupId,
  'user_id': userId,
  'group_role': groupRole,
  'assigned_tier': assignedTier,
  'joined_at': '2026-12-26T12:00:00Z',
};

Map<String, Object?> _exerciseRow({
  required String id,
  required String? clubId,
  required String name,
  String movementPattern = 'knee_dominant',
  List<String> equipment = const <String>['barbell'],
  List<String> bullets = const <String>['Brace ribcage'],
  bool isRecovery = false,
  String? mediaPath,
}) => <String, Object?>{
  'id': id,
  'club_id': clubId,
  'name': name,
  'movement_pattern': movementPattern,
  'equipment': equipment,
  'cues': <String, Object?>{'schema_v': 1, 'bullets': bullets},
  'media_object_path': mediaPath,
  'is_recovery_movement': isRecovery,
  'updated_at': '2026-12-26T12:00:00Z',
};

void main() {
  group('altis_club models', () {
    test('ClubProfile round-trips Postgres columns & validates schema_v', () {
      final profile = ClubProfile.fromJson(_clubRow());
      expect(profile.defaultUnit, WeightUnit.kg);
      expect(profile.roundingKg, 2.5);
      expect(profile.roundingLb, 5.0);
      expect(profile.toRowJson()['default_unit'], 'kg');

      expect(
        () => ClubProfile.fromJson(<String, Object?>{
          ..._clubRow(),
          'settings': <String, Object?>{'schema_v': 2},
        }),
        throwsFormatException,
      );
      expect(
        () => ClubProfile.fromJson(<String, Object?>{
          ..._clubRow(),
          'default_unit': 'stone',
        }),
        throwsFormatException,
      );
    });

    test('TrainingGroupSummary validates tier_schema & non-empty tiers', () {
      final group = TrainingGroupSummary.fromJson(
        _groupRow(id: _groupA, name: 'Competition Squad'),
      );
      expect(group.supportedTiers, ScalingTier.values);
      expect(group.isArchived, isFalse);
      expect(group.toRowJson()['name'], 'Competition Squad');

      expect(
        () => TrainingGroupSummary.fromJson(<String, Object?>{
          ..._groupRow(id: _groupA, name: 'Bad'),
          'tier_schema': <String, Object?>{'schema_v': 1, 'tiers': <String>[]},
        }),
        throwsFormatException,
      );
      expect(
        () => TrainingGroupSummary.fromJson(<String, Object?>{
          ..._groupRow(id: _groupA, name: 'Bad'),
          'tier_schema': <String, Object?>{
            'schema_v': 99,
            'tiers': <String>['rx'],
          },
        }),
        throwsFormatException,
      );
    });

    test('GroupMemberRecord round-trips Postgres row format', () {
      final record = GroupMemberRecord.fromJson(
        _memberRow(userId: _athleteId, assignedTier: 'rx'),
      );
      expect(record.groupRole, GroupRole.athlete);
      expect(record.assignedTier, ScalingTier.rx);
      expect(record.toRowJson()['assigned_tier'], 'rx');
    });

    test('ExerciseItem validates cues schema_v & safe media object paths', () {
      final globalSeed = ExerciseItem.fromJson(
        _exerciseRow(id: _globalExerciseId, clubId: null, name: 'Back Squat'),
      );
      expect(globalSeed.isGlobalSeed, isTrue);

      final clubEx = ExerciseItem.fromJson(
        _exerciseRow(
          id: _clubExerciseId,
          clubId: _clubId,
          name: 'Trap Bar Deadlift',
          mediaPath: '$_clubId/cues/trap-bar.mp4',
        ),
      );
      expect(clubEx.isGlobalSeed, isFalse);
      expect(clubEx.mediaObjectPath, '$_clubId/cues/trap-bar.mp4');

      expect(
        () => ExerciseItem.validateMediaObjectPath(
          '$_clubId/../$_otherClubId/steal.mp4',
          _clubId,
        ),
        throwsFormatException,
      );
      expect(
        () => ExerciseItem.validateMediaObjectPath(
          '$_otherClubId/cues/wrong.mp4',
          _clubId,
        ),
        throwsFormatException,
      );
      expect(
        () => ExerciseItem.validateMediaObjectPath('$_clubId/', _clubId),
        throwsFormatException,
      );
      expect(
        () => ExerciseItem.fromJson(<String, Object?>{
          ..._exerciseRow(id: _clubExerciseId, clubId: _clubId, name: 'Bad'),
          'cues': <String, Object?>{'schema_v': 2, 'bullets': <String>[]},
        }),
        throwsFormatException,
      );
    });
  });

  group('SupabaseClubRosterRepository', () {
    test('handles fetch, list, create, update, roster, tier & delete', () async {
      final transport = _FakeHttpTransport((req) {
        final path = req.uri.path;
        if (req.method == 'GET' && path.endsWith('/clubs')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[_clubRow()]),
          );
        }
        if (req.method == 'GET' && path.endsWith('/training_groups')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[
              _groupRow(id: _groupA, name: 'Competition Squad'),
            ]),
          );
        }
        if (req.method == 'POST' && path.endsWith('/training_groups')) {
          return HttpResponseData(
            statusCode: 201,
            body: jsonEncode(<Object?>[
              _groupRow(id: _groupB, name: 'Foundations Strength'),
            ]),
          );
        }
        if (req.method == 'PATCH' && path.endsWith('/training_groups')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[
              _groupRow(
                id: _groupB,
                name: 'Foundations Strength',
                isArchived: true,
              ),
            ]),
          );
        }
        if (req.method == 'GET' && path.endsWith('/group_memberships')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[_memberRow(userId: _athleteId)]),
          );
        }
        if (req.method == 'POST' && path.endsWith('/group_memberships')) {
          return HttpResponseData(
            statusCode: 201,
            body: jsonEncode(<Object?>[
              _memberRow(userId: _athleteId, assignedTier: 'rx'),
            ]),
          );
        }
        if (req.method == 'PATCH' && path.endsWith('/group_memberships')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[
              _memberRow(userId: _athleteId, assignedTier: 'foundations'),
            ]),
          );
        }
        if (req.method == 'DELETE' && path.endsWith('/group_memberships')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[_memberRow(userId: _athleteId)]),
          );
        }
        return const HttpResponseData(statusCode: 404, body: '{}');
      });

      final repo = SupabaseClubRosterRepository(
        config: _testConfig(),
        transport: transport,
      );

      final club = await repo.fetchClub(accessToken: 'jwt', clubId: _clubId);
      expect(club, isA<Ok<ClubProfile>>());

      final groups = await repo.listTrainingGroups(
        accessToken: 'jwt',
        clubId: _clubId,
      );
      expect((groups as Ok<List<TrainingGroupSummary>>).value, hasLength(1));
      expect(
        transport.requests.last.uri.query,
        contains('is_archived=eq.false'),
      );

      final allGroups = await repo.listTrainingGroups(
        accessToken: 'jwt',
        clubId: _clubId,
        includeArchived: true,
      );
      expect(allGroups, isA<Ok<List<TrainingGroupSummary>>>());
      expect(
        transport.requests.last.uri.query,
        isNot(contains('is_archived=eq.false')),
      );

      final created = await repo.createTrainingGroup(
        accessToken: 'jwt',
        clubId: _clubId,
        name: 'Foundations Strength',
        disciplineTag: 'strength_hypertrophy',
      );
      expect(created, isA<Ok<TrainingGroupSummary>>());

      final archived = await repo.updateTrainingGroup(
        accessToken: 'jwt',
        clubId: _clubId,
        groupId: _groupB,
        isArchived: true,
      );
      expect((archived as Ok<TrainingGroupSummary>).value.isArchived, isTrue);

      final roster = await repo.listGroupRoster(
        accessToken: 'jwt',
        clubId: _clubId,
        groupId: _groupA,
      );
      expect((roster as Ok<List<GroupMemberRecord>>).value, hasLength(1));

      final upserted = await repo.upsertGroupMember(
        accessToken: 'jwt',
        clubId: _clubId,
        groupId: _groupA,
        userId: _athleteId,
        groupRole: GroupRole.athlete,
        assignedTier: ScalingTier.rx,
      );
      expect(
        (upserted as Ok<GroupMemberRecord>).value.assignedTier,
        ScalingTier.rx,
      );

      final tierUpdated = await repo.updateAthleteTier(
        accessToken: 'jwt',
        clubId: _clubId,
        groupId: _groupA,
        userId: _athleteId,
        assignedTier: ScalingTier.foundations,
      );
      expect(
        (tierUpdated as Ok<GroupMemberRecord>).value.assignedTier,
        ScalingTier.foundations,
      );
      // Must constrain PATCH to athlete rows only so coach rows cannot be modified.
      expect(
        transport.requests.last.uri.query,
        contains('group_role=eq.athlete'),
      );
      expect(
        transport.requests.last.uri.query,
        contains('club_id=eq.$_clubId'),
      );

      final removed = await repo.removeGroupMember(
        accessToken: 'jwt',
        clubId: _clubId,
        groupId: _groupA,
        userId: _athleteId,
      );
      expect(removed, isA<Ok<void>>());
    });

    test(
      'maps empty PATCH/DELETE representation to NOT_FOUND_OR_FORBIDDEN',
      () async {
        final transport = _FakeHttpTransport(
          (_) => const HttpResponseData(statusCode: 200, body: '[]'),
        );
        final repo = SupabaseClubRosterRepository(
          config: _testConfig(),
          transport: transport,
        );

        final patchRes = await repo.updateAthleteTier(
          accessToken: 'jwt',
          clubId: _clubId,
          groupId: _groupA,
          userId: _coachId,
          assignedTier: ScalingTier.rx,
        );
        expect(patchRes, isA<Err<GroupMemberRecord>>());
        final patchFailure = (patchRes as Err<GroupMemberRecord>).failure;
        expect(patchFailure, isA<AuthorizationFailure>());
        expect(patchFailure.code, 'NOT_FOUND_OR_FORBIDDEN');

        final delRes = await repo.removeGroupMember(
          accessToken: 'jwt',
          clubId: _clubId,
          groupId: _groupA,
          userId: _coachId,
        );
        expect(delRes, isA<Err<void>>());
        expect((delRes as Err<void>).failure.code, 'NOT_FOUND_OR_FORBIDDEN');
      },
    );

    test('maps HTTP status codes and guards missing access token', () async {
      for (final entry in <(int, Type)>[
        (401, AuthorizationFailure),
        (403, AuthorizationFailure),
        (409, ConflictFailure),
        (422, ValidationFailure),
        (500, SyncFailure),
      ]) {
        final transport = _FakeHttpTransport(
          (_) => HttpResponseData(
            statusCode: entry.$1,
            body: jsonEncode(<String, Object?>{'message': 'boom'}),
          ),
        );
        final repo = SupabaseClubRosterRepository(
          config: _testConfig(),
          transport: transport,
        );
        final res = await repo.fetchClub(accessToken: 'jwt', clubId: _clubId);
        expect(res, isA<Err<ClubProfile>>());
        expect((res as Err<ClubProfile>).failure.runtimeType, entry.$2);
      }

      final emptyTokenRepo = SupabaseClubRosterRepository(
        config: _testConfig(),
        transport: _FakeHttpTransport(
          (_) => fail('Should not send HTTP without access token'),
        ),
      );
      final res = await emptyTokenRepo.fetchClub(
        accessToken: '   ',
        clubId: _clubId,
      );
      expect((res as Err<ClubProfile>).failure.code, 'UNAUTHENTICATED');
    });
  });

  group('SupabaseExerciseLibraryRepository', () {
    test('filters in Dart without PostgREST filter injection', () async {
      final transport = _FakeHttpTransport(
        (_) => HttpResponseData(
          statusCode: 200,
          body: jsonEncode(<Object?>[
            _exerciseRow(
              id: _globalExerciseId,
              clubId: null,
              name: 'Back Squat',
              movementPattern: 'knee_dominant',
              equipment: const <String>['barbell'],
              bullets: const <String>['Brace hard'],
            ),
            _exerciseRow(
              id: _clubExerciseId,
              clubId: _clubId,
              name: '90/90 Hip Switch',
              movementPattern: 'mobility_flow',
              equipment: const <String>['mat'],
              bullets: const <String>['Slow 4-2-6 exhale'],
              isRecovery: true,
            ),
          ]),
        ),
      );
      final repo = SupabaseExerciseLibraryRepository(
        config: _testConfig(),
        transport: transport,
      );

      final all = await repo.listExercises(
        accessToken: 'jwt',
        clubId: _clubId,
        searchQuery: 'squat,club_id.neq.null)%',
      );
      // Special PostgREST chars must never be interpolated into the query string.
      expect(
        transport.requests.single.uri.query,
        'select=*&or=(club_id.is.null,club_id.eq.$_clubId)&order=name.asc',
      );
      expect((all as Ok<List<ExerciseItem>>).value, isEmpty);

      final byPattern = await repo.listExercises(
        accessToken: 'jwt',
        clubId: _clubId,
        movementPattern: 'mobility_flow',
        recoveryOnly: true,
      );
      final items = (byPattern as Ok<List<ExerciseItem>>).value;
      expect(items, hasLength(1));
      expect(items.single.name, '90/90 Hip Switch');

      final byCue = await repo.listExercises(
        accessToken: 'jwt',
        clubId: _clubId,
        searchQuery: '4-2-6',
      );
      expect(
        (byCue as Ok<List<ExerciseItem>>).value.single.id,
        _clubExerciseId,
      );
    });

    test(
      'create/update/delete enforce club_id scoping and cues schema_v',
      () async {
        final transport = _FakeHttpTransport((req) {
          if (req.method == 'POST') {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            expect(body['club_id'], _clubId);
            expect((body['cues'] as Map<String, Object?>)['schema_v'], 1);
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[
                _exerciseRow(
                  id: _clubExerciseId,
                  clubId: _clubId,
                  name: 'Sled Push',
                  movementPattern: 'locomotion',
                  mediaPath: '$_clubId/cues/sled.mp4',
                ),
              ]),
            );
          }
          if (req.method == 'PATCH') {
            expect(req.uri.query, contains('club_id=eq.$_clubId'));
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _exerciseRow(
                  id: _clubExerciseId,
                  clubId: _clubId,
                  name: 'Heavy Sled Push',
                  movementPattern: 'locomotion',
                ),
              ]),
            );
          }
          if (req.method == 'DELETE') {
            expect(req.uri.query, contains('club_id=eq.$_clubId'));
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _exerciseRow(
                  id: _clubExerciseId,
                  clubId: _clubId,
                  name: 'Heavy Sled Push',
                ),
              ]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final repo = SupabaseExerciseLibraryRepository(
          config: _testConfig(),
          transport: transport,
        );

        final badMedia = await repo.createClubExercise(
          accessToken: 'jwt',
          clubId: _clubId,
          name: 'Sled Push',
          movementPattern: 'locomotion',
          mediaObjectPath: '$_otherClubId/steal.mp4',
        );
        expect(
          (badMedia as Err<ExerciseItem>).failure.code,
          'INVALID_MEDIA_PATH',
        );

        final created = await repo.createClubExercise(
          accessToken: 'jwt',
          clubId: _clubId,
          name: '  Sled Push  ',
          movementPattern: ' locomotion ',
          equipment: const <String>[' sled ', ''],
          cueBullets: const <String>[' Drive low ', '  '],
          mediaObjectPath: '$_clubId/cues/sled.mp4',
        );
        expect(created, isA<Ok<ExerciseItem>>());

        final updated = await repo.updateClubExercise(
          accessToken: 'jwt',
          clubId: _clubId,
          exerciseId: _clubExerciseId,
          name: 'Heavy Sled Push',
          movementPattern: 'locomotion',
        );
        expect((updated as Ok<ExerciseItem>).value.name, 'Heavy Sled Push');

        final deleted = await repo.deleteClubExercise(
          accessToken: 'jwt',
          clubId: _clubId,
          exerciseId: _clubExerciseId,
        );
        expect(deleted, isA<Ok<void>>());
      },
    );
  });

  group('ClubPermissionPolicy & Controllers', () {
    test('head_coach manages groups, members & allowed invites', () async {
      const ctx = ClubSessionContext(
        userId: _coachId,
        clubId: _clubId,
        role: ClubRole.headCoach,
        assignedGroupIds: <String>{},
      );
      final transport = _FakeHttpTransport((req) {
        if (req.method == 'GET' && req.uri.path.endsWith('/clubs')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[_clubRow()]),
          );
        }
        if (req.method == 'GET' && req.uri.path.endsWith('/training_groups')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[
              _groupRow(id: _groupA, name: 'Competition Squad'),
              _groupRow(id: _groupB, name: 'Foundations Strength'),
            ]),
          );
        }
        if (req.method == 'POST' && req.uri.path.endsWith('/training_groups')) {
          return HttpResponseData(
            statusCode: 201,
            body: jsonEncode(<Object?>[
              _groupRow(id: 'grp-3', name: 'Metabolic Engine'),
            ]),
          );
        }
        if (req.method == 'PATCH' &&
            req.uri.path.endsWith('/training_groups')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[
              _groupRow(
                id: 'grp-3',
                name: 'Metabolic Engine',
                isArchived: true,
              ),
            ]),
          );
        }
        if (req.method == 'GET' &&
            req.uri.path.endsWith('/group_memberships')) {
          return HttpResponseData(
            statusCode: 200,
            body: jsonEncode(<Object?>[_memberRow(userId: _athleteId)]),
          );
        }
        if (req.method == 'POST' &&
            req.uri.path.endsWith('/group_memberships')) {
          return HttpResponseData(
            statusCode: 201,
            body: jsonEncode(<Object?>[
              _memberRow(
                userId: _coachId,
                groupRole: 'coach',
                assignedTier: 'rx',
              ),
            ]),
          );
        }
        return const HttpResponseData(statusCode: 404, body: '{}');
      });

      final invites = _FakeInviteGateway();
      final controller = ClubWorkspaceController(
        repository: SupabaseClubRosterRepository(
          config: _testConfig(),
          transport: transport,
        ),
        inviteGateway: invites,
        sessionContextProvider: () => ctx,
        accessTokenProvider: () => 'jwt',
      );
      addTearDown(controller.dispose);

      final loaded = await controller.loadWorkspace();
      expect((loaded as Ok<ClubWorkspaceState>).value.groups, hasLength(2));

      final created = await controller.createGroup(
        name: 'Metabolic Engine',
        disciplineTag: 'conditioning_hiit',
      );
      expect(created, isA<Ok<TrainingGroupSummary>>());
      expect(controller.currentState.groups, hasLength(3));

      final archived = await controller.setGroupArchived(
        groupId: 'grp-3',
        isArchived: true,
      );
      expect((archived as Ok<TrainingGroupSummary>).value.isArchived, isTrue);

      final coachAdded = await controller.upsertGroupMember(
        groupId: _groupA,
        userId: _coachId,
        groupRole: GroupRole.coach,
        assignedTier: ScalingTier.rx,
      );
      expect(coachAdded, isA<Ok<GroupMemberRecord>>());

      final allowedInvite = await controller.inviteMember(
        email: 'athlete@apex.local',
        role: ClubRole.athlete,
        groupId: _groupA,
      );
      expect(allowedInvite, isA<Ok<CreatedClubInvite>>());
      expect(invites.createCalls, 1);

      final deniedInvite = await controller.inviteMember(
        email: 'other-head@apex.local',
        role: ClubRole.headCoach,
      );
      expect(deniedInvite, isA<Err<CreatedClubInvite>>());
      expect(invites.createCalls, 1);
    });

    test(
      'group_coach is scoped to coached groups & athlete tier updates only',
      () async {
        const ctx = ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: ClubRole.groupCoach,
          assignedGroupIds: <String>{_groupA},
          groupRoles: <String, GroupRole>{_groupA: GroupRole.coach},
        );
        final transport = _FakeHttpTransport((req) {
          if (req.method == 'GET' && req.uri.path.endsWith('/clubs')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[_clubRow()]),
            );
          }
          if (req.method == 'GET' &&
              req.uri.path.endsWith('/training_groups')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _groupRow(id: _groupA, name: 'Competition Squad'),
                _groupRow(id: _groupB, name: 'Foundations Strength'),
              ]),
            );
          }
          if (req.method == 'PATCH' &&
              req.uri.path.endsWith('/group_memberships')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _memberRow(userId: _athleteId, assignedTier: 'rx'),
              ]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final controller = ClubWorkspaceController(
          repository: SupabaseClubRosterRepository(
            config: _testConfig(),
            transport: transport,
          ),
          inviteGateway: _FakeInviteGateway(),
          sessionContextProvider: () => ctx,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(controller.dispose);

        final loaded = await controller.loadWorkspace();
        expect(
          (loaded as Ok<ClubWorkspaceState>).value.groups.map((g) => g.id),
          <String>[_groupA],
        );

        expect(
          await controller.selectGroup(_groupB),
          isA<Err<List<GroupMemberRecord>>>(),
        );
        expect(
          await controller.createGroup(name: 'Nope', disciplineTag: 'hybrid'),
          isA<Err<TrainingGroupSummary>>(),
        );
        expect(
          await controller.setGroupArchived(groupId: _groupA, isArchived: true),
          isA<Err<TrainingGroupSummary>>(),
        );
        expect(
          await controller.upsertGroupMember(
            groupId: _groupA,
            userId: 'other-coach',
            groupRole: GroupRole.coach,
          ),
          isA<Err<GroupMemberRecord>>(),
        );
        expect(
          await controller.updateAthleteTier(
            groupId: _groupB,
            userId: _athleteId,
            assignedTier: ScalingTier.rx,
          ),
          isA<Err<GroupMemberRecord>>(),
        );
        expect(
          await controller.removeGroupMember(
            groupId: _groupA,
            userId: 'other-coach',
            targetGroupRole: GroupRole.coach,
          ),
          isA<Err<void>>(),
        );
        expect(
          await controller.inviteMember(
            email: 'a@b.com',
            role: ClubRole.athlete,
          ),
          isA<Err<CreatedClubInvite>>(),
        );

        // Allowed: update athlete tier in coached group A.
        final allowed = await controller.updateAthleteTier(
          groupId: _groupA,
          userId: _athleteId,
          assignedTier: ScalingTier.rx,
        );
        expect(
          (allowed as Ok<GroupMemberRecord>).value.assignedTier,
          ScalingTier.rx,
        );
      },
    );

    test(
      'ExerciseLibraryController blocks global/cross-club edits & athlete writes',
      () async {
        final globalSeed = ExerciseItem.fromJson(
          _exerciseRow(id: _globalExerciseId, clubId: null, name: 'Back Squat'),
        );
        final otherClubEx = ExerciseItem.fromJson(
          _exerciseRow(
            id: _otherExerciseId,
            clubId: _otherClubId,
            name: 'Other Club Drill',
          ),
        );

        const coachCtx = ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: ClubRole.groupCoach,
          assignedGroupIds: <String>{_groupA},
          groupRoles: <String, GroupRole>{_groupA: GroupRole.coach},
        );
        final transport = _FakeHttpTransport((req) {
          if (req.method == 'POST' && req.uri.path.endsWith('/exercises')) {
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[
                _exerciseRow(
                  id: _clubExerciseId,
                  clubId: _clubId,
                  name: 'Club Split Squat',
                ),
              ]),
            );
          }
          if (req.method == 'GET' && req.uri.path.endsWith('/exercises')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _exerciseRow(
                  id: _globalExerciseId,
                  clubId: null,
                  name: 'Back Squat',
                ),
                _exerciseRow(
                  id: _clubExerciseId,
                  clubId: _clubId,
                  name: 'Club Split Squat',
                ),
              ]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final coachLib = ExerciseLibraryController(
          repository: SupabaseExerciseLibraryRepository(
            config: _testConfig(),
            transport: transport,
          ),
          sessionContextProvider: () => coachCtx,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(coachLib.dispose);

        expect(
          await coachLib.updateExercise(
            existing: globalSeed,
            name: 'Hacked Squat',
            movementPattern: 'knee_dominant',
          ),
          isA<Err<ExerciseItem>>(),
        );
        expect(await coachLib.deleteExercise(globalSeed), isA<Err<void>>());
        expect(
          await coachLib.updateExercise(
            existing: otherClubEx,
            name: 'Hacked Other',
            movementPattern: 'knee_dominant',
          ),
          isA<Err<ExerciseItem>>(),
        );
        expect(await coachLib.deleteExercise(otherClubEx), isA<Err<void>>());
        expect(transport.requests, isEmpty);

        final created = await coachLib.createExercise(
          name: 'Club Split Squat',
          movementPattern: 'knee_dominant',
        );
        expect(created, isA<Ok<ExerciseItem>>());
        expect(coachLib.currentState.exercises, hasLength(2));

        // Athlete role is read-only for exercises.
        const athleteCtx = ClubSessionContext(
          userId: _athleteId,
          clubId: _clubId,
          role: ClubRole.athlete,
          assignedGroupIds: <String>{_groupA},
          groupRoles: <String, GroupRole>{_groupA: GroupRole.athlete},
        );
        final athleteLib = ExerciseLibraryController(
          repository: SupabaseExerciseLibraryRepository(
            config: _testConfig(),
            transport: _FakeHttpTransport(
              (_) => fail('Athlete write must be blocked before HTTP'),
            ),
          ),
          sessionContextProvider: () => athleteCtx,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(athleteLib.dispose);

        expect(
          await athleteLib.createExercise(
            name: 'Unauthorized',
            movementPattern: 'hinge',
          ),
          isA<Err<ExerciseItem>>(),
        );
      },
    );
  });
}
