import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:test/test.dart';

const String _clubId = '01940000-0000-7000-8000-000000000001';
const String _groupA = '01940000-0000-7000-8000-000000000101';
const String _groupB = '01940000-0000-7000-8000-000000000102';
const String _coachId = '01940000-0000-7000-8000-000000000302';
const String _athleteId = '01940000-0000-7000-8000-000000000301';
const String _exSquat = '01940000-0000-7000-8000-000000001001';
const String _exRow = '01940000-0000-7000-8000-000000001002';
const String _exSprint = '01940000-0000-7000-8000-000000001003';
const String _exMobility = '01940000-0000-7000-8000-000000001004';
const String _programId = '01940000-0000-7000-8000-000000002001';
const String _weekId = '01940000-0000-7000-8000-000000002101';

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

SupabaseEnvConfig _testConfig() => SupabaseEnvConfig.validated(
  url: 'https://example.supabase.co',
  publishableKey: 'sb_publishable_test_key',
);

Map<String, Object?> _programRow({
  String id = _programId,
  String category = 'periodized_hybrid',
  String title = '6-Week Hybrid Base',
  String status = 'draft',
  bool requiresAck = false,
  int version = 1,
}) => <String, Object?>{
  'id': id,
  'club_id': _clubId,
  'category': category,
  'title': title,
  'description': 'Concurrent strength + engine block',
  'requires_non_medical_ack': requiresAck,
  'version': version,
  'status': status,
  'updated_at': '2026-12-26T12:00:00Z',
};

Map<String, Object?> _weekRow({
  String id = _weekId,
  int weekNumber = 1,
  Object deloadFactor = 1.0,
}) => <String, Object?>{
  'id': id,
  'club_id': _clubId,
  'program_id': _programId,
  'week_number': weekNumber,
  'phase_label': 'Accumulation',
  'deload_factor': deloadFactor,
  'updated_at': '2026-12-26T12:00:00Z',
};

Map<String, Object?> _assignmentRow({
  String id = 'asgn-1',
  String groupId = _groupA,
  String startsOn = '2026-12-26',
}) => <String, Object?>{
  'id': id,
  'club_id': _clubId,
  'program_id': _programId,
  'group_id': groupId,
  'starts_on': startsOn,
  'active_week_offset': 0,
  'updated_at': '2026-12-26T12:00:00Z',
};

Map<String, Object?> _templateRow({
  required String id,
  required int dayOfWeek,
  required String title,
  int version = 1,
  List<Map<String, Object?>> blocks = const <Map<String, Object?>>[],
}) => <String, Object?>{
  'id': id,
  'club_id': _clubId,
  'program_week_id': _weekId,
  'day_of_week': dayOfWeek,
  'title': title,
  'estimated_minutes': 55,
  'coach_brief': 'Move cleanly',
  'version': version,
  'workout_blocks': blocks,
};

void main() {
  group('altis_programs models & presets', () {
    test(
      'ProgramTrackSummary preserves legacy ctor & enforces mobility ack',
      () {
        const legacy = ProgramTrackSummary(
          id: _programId,
          clubId: _clubId,
          title: 'Mobility Flow',
          category: ProgramCategory.mobilityRecovery,
          version: 1,
        );
        expect(legacy.requiresNonMedicalAck, isTrue);
        expect(legacy.toRowJson()['requires_non_medical_ack'], isTrue);

        expect(
          () => ProgramTrackSummary.fromJson(
            _programRow(category: 'mobility_recovery', requiresAck: false),
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'ProgramWeek accepts numeric & decimal string deload_factor and bounds',
      () {
        final fromNum = ProgramWeek.fromJson(_weekRow(deloadFactor: 0.90));
        expect(fromNum.deloadFactor, 0.90);

        final fromStr = ProgramWeek.fromJson(_weekRow(deloadFactor: '0.85'));
        expect(fromStr.deloadFactor, 0.85);

        expect(
          () => ProgramWeek.fromJson(_weekRow(deloadFactor: 0)),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => ProgramWeek.fromJson(_weekRow(deloadFactor: 1.75)),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => ProgramWeek.fromJson(_weekRow(weekNumber: 0)),
          throwsFormatException,
        );
      },
    );

    test('ProgramAssignment validates strict YYYY-MM-DD dates & order', () {
      final valid = ProgramAssignment.fromJson(_assignmentRow());
      expect(valid.startsOn, '2026-12-26');
      expect(valid.toRowJson()['group_id'], _groupA);

      expect(
        () =>
            ProgramAssignment.fromJson(_assignmentRow(startsOn: '2026-02-30')),
        throwsFormatException,
      );
      expect(
        () => ProgramAssignment.fromJson(<String, Object?>{
          ..._assignmentRow(startsOn: '2026-12-26'),
          'ends_on': '2026-12-20',
        }),
        throwsFormatException,
      );
    });

    test(
      'ProgramBlockPreset covers all 10 BlockTypes & 7 PrescriptionTypes',
      () {
        final blocks = <WorkoutBlock>[
          ProgramBlockPreset.strengthStraightSets(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 0,
            exerciseId: _exSquat,
          ),
          ProgramBlockPreset.strengthStraightSets(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 1,
            exerciseId: _exSquat,
            fixedLoad: 80,
          ),
          ProgramBlockPreset.superset(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 2,
            primaryExerciseId: _exSquat,
            secondaryExerciseId: _exRow,
          ),
          ProgramBlockPreset.circuit(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 3,
            exerciseIds: const <String>[_exSquat, _exRow],
          ),
          ProgramBlockPreset.conditioningEmom(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 4,
            exerciseId: _exRow,
          ),
          ProgramBlockPreset.conditioningAmrap(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 5,
            exerciseId: _exRow,
          ),
          ProgramBlockPreset.conditioningForTime(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 6,
            exerciseId: _exRow,
          ),
          ProgramBlockPreset.conditioningInterval(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 7,
            exerciseId: _exRow,
          ),
          ProgramBlockPreset.sportSkillDrill(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 8,
            exerciseId: _exSprint,
          ),
          ProgramBlockPreset.mobilityFlow(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 9,
            exerciseId: _exMobility,
          ),
          ProgramBlockPreset.benchmarkTest(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 10,
            exerciseId: _exSquat,
          ),
        ];

        expect(
          blocks.map((b) => b.blockType).toSet(),
          BlockType.values.toSet(),
        );
        expect(
          blocks.expand((b) => b.items).map((i) => i.prescriptionType).toSet(),
          PrescriptionType.values.toSet(),
        );
      },
    );
  });

  group('SupabaseProgramAuthoringRepository', () {
    test(
      'enforces optimistic concurrency VERSION_CONFLICT vs NOT_FOUND_OR_FORBIDDEN',
      () async {
        var patchCalls = 0;
        final conflictTransport = _FakeHttpTransport((req) {
          if (req.method == 'PATCH' && req.uri.path.endsWith('/programs')) {
            patchCalls++;
            expect(req.uri.query, contains('version=eq.1'));
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            expect(body['version'], 2);
            return const HttpResponseData(statusCode: 200, body: '[]');
          }
          if (req.method == 'GET' && req.uri.path.endsWith('/programs')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                <String, Object?>{'id': _programId, 'version': 2},
              ]),
            );
          }
          if (req.method == 'PATCH' &&
              req.uri.path.endsWith('/workout_templates')) {
            expect(req.uri.query, contains('version=eq.3'));
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            expect(body['version'], 4);
            return const HttpResponseData(statusCode: 200, body: '[]');
          }
          if (req.method == 'GET' &&
              req.uri.path.endsWith('/workout_templates')) {
            return const HttpResponseData(statusCode: 200, body: '[]');
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final repo = SupabaseProgramAuthoringRepository(
          config: _testConfig(),
          transport: conflictTransport,
        );

        final programConflict = await repo.updateProgram(
          accessToken: 'jwt',
          clubId: _clubId,
          programId: _programId,
          expectedVersion: 1,
          title: 'Stale Title',
        );
        expect(patchCalls, 1);
        expect(programConflict, isA<Err<ProgramTrackSummary>>());
        expect(
          (programConflict as Err<ProgramTrackSummary>).failure,
          isA<ConflictFailure>(),
        );
        expect(programConflict.failure.code, 'VERSION_CONFLICT');

        final templateMissing = await repo.updateWorkoutTemplate(
          accessToken: 'jwt',
          clubId: _clubId,
          templateId: 'missing-tpl',
          expectedVersion: 3,
          title: 'Updated',
        );
        expect(templateMissing, isA<Err<WorkoutTemplate>>());
        expect(
          (templateMissing as Err<WorkoutTemplate>).failure,
          isA<AuthorizationFailure>(),
        );
        expect(templateMissing.failure.code, 'NOT_FOUND_OR_FORBIDDEN');
      },
    );

    test(
      'validates scaling_variants eagerly before HTTP & reorders safely',
      () async {
        final transport = _FakeHttpTransport((req) {
          if (req.method == 'PATCH') {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                <String, Object?>{'id': 'b-1', 'position': 0},
              ]),
            );
          }
          fail('Unexpected request: ${req.method} ${req.uri}');
        });
        final repo = SupabaseProgramAuthoringRepository(
          config: _testConfig(),
          transport: transport,
        );

        const badItem = BlockItem(
          id: 'item-bad',
          clubId: _clubId,
          workoutBlockId: 'blk-1',
          exerciseId: _exSquat,
          position: 0,
          prescription: Pct1RmPrescription(
            sets: 4,
            repsMin: 5,
            repsMax: 5,
            pct1rm: 0.80,
          ),
          scalingVariants: <ScalingTier, TierScalingOverride>{
            ScalingTier.foundations: TierScalingOverride(
              prescriptionPatch: <String, Object?>{'pct_1rm': 2.5},
            ),
          },
        );
        final badRes = await repo.upsertBlockItem(
          accessToken: 'jwt',
          clubId: _clubId,
          item: badItem,
        );
        expect(badRes, isA<Err<BlockItem>>());
        expect(
          (badRes as Err<BlockItem>).failure.code,
          'INVALID_SCALING_VARIANT',
        );
        expect(transport.requests, isEmpty);

        final dupRes = await repo.reorderWorkoutBlocks(
          accessToken: 'jwt',
          clubId: _clubId,
          workoutTemplateId: 'tpl-1',
          orderedBlockIds: const <String>['b-1', 'b-1'],
        );
        expect((dupRes as Err<void>).failure.code, 'DUPLICATE_IDS');
        expect(transport.requests, isEmpty);

        final reorderOk = await repo.reorderWorkoutBlocks(
          accessToken: 'jwt',
          clubId: _clubId,
          workoutTemplateId: 'tpl-1',
          orderedBlockIds: const <String>['b-2', 'b-1'],
        );
        expect(reorderOk, isA<Ok<void>>());
        expect(transport.requests, hasLength(2));
        expect(jsonDecode(transport.requests[0].body!), <String, Object?>{
          'position': 0,
        });
        expect(jsonDecode(transport.requests[1].body!), <String, Object?>{
          'position': 1,
        });
      },
    );
  });

  group('ProgramBuilderController & RBAC', () {
    test(
      'authors 5-day multi-category week, auto-upgrades ack, and previews scaled tiers',
      () async {
        const headCoach = ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: ClubRole.headCoach,
          assignedGroupIds: <String>{},
        );
        var programVersion = 1;
        var programAck = false;
        var nextDayId = 0;

        final transport = _FakeHttpTransport((req) {
          final path = req.uri.path;
          if (req.method == 'POST' && path.endsWith('/programs')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[
                _programRow(
                  category: body['category']! as String,
                  title: body['title']! as String,
                  requiresAck: body['requires_non_medical_ack']! as bool,
                  version: programVersion,
                ),
              ]),
            );
          }
          if (req.method == 'PATCH' && path.endsWith('/programs')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            programVersion = body['version']! as int;
            if (body['requires_non_medical_ack'] is bool) {
              programAck = body['requires_non_medical_ack']! as bool;
            }
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _programRow(requiresAck: programAck, version: programVersion),
              ]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/program_weeks')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[
                _weekRow(
                  weekNumber: body['week_number']! as int,
                  deloadFactor: body['deload_factor']! as num,
                ),
              ]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/workout_templates')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            nextDayId++;
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[
                _templateRow(
                  id: 'tpl-$nextDayId',
                  dayOfWeek: body['day_of_week']! as int,
                  title: body['title']! as String,
                ),
              ]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/workout_blocks')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[body]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/block_items')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[body]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final controller = ProgramBuilderController(
          repository: SupabaseProgramAuthoringRepository(
            config: _testConfig(),
            transport: transport,
          ),
          sessionContextProvider: () => headCoach,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(controller.dispose);

        expect(
          await controller.createProgram(
            title: '6-Week Hybrid Base',
            category: ProgramCategory.periodizedHybrid,
          ),
          isA<Ok<ProgramTrackSummary>>(),
        );
        expect(
          controller.currentState.activeProgram!.requiresNonMedicalAck,
          isFalse,
        );

        // Wave/deload week (0.90) scaling check.
        expect(
          await controller.addWeek(
            weekNumber: 1,
            phaseLabel: 'Deload',
            deloadFactor: 0.90,
          ),
          isA<Ok<ProgramWeek>>(),
        );

        // Day 1: Strength with cross-type Foundations scaling variant.
        final day1 =
            (await controller.createDayTemplate(
                      dayOfWeek: 1,
                      title: 'Lower Strength',
                    )
                    as Ok<WorkoutTemplate>)
                .value;
        await controller.saveBlock(
          ProgramBlockPreset.strengthStraightSets(
            clubId: _clubId,
            workoutTemplateId: day1.id,
            position: 0,
            exerciseId: _exSquat,
            pct1rm: 0.80,
            scalingVariants: const <ScalingTier, TierScalingOverride>{
              ScalingTier.foundations: TierScalingOverride(
                prescriptionType: PrescriptionType.rpeRir,
                prescriptionPatch: <String, Object?>{
                  'sets': 3,
                  'reps_min': 8,
                  'reps_max': 8,
                  'target_rpe': 7.0,
                },
              ),
            },
          ),
        );

        // Day 2: Conditioning EMOM.
        final day2 =
            (await controller.createDayTemplate(
                      dayOfWeek: 2,
                      title: 'Engine EMOM',
                    )
                    as Ok<WorkoutTemplate>)
                .value;
        await controller.saveBlock(
          ProgramBlockPreset.conditioningEmom(
            clubId: _clubId,
            workoutTemplateId: day2.id,
            position: 0,
            exerciseId: _exRow,
          ),
        );

        // Day 3: Sport Skill.
        final day3 =
            (await controller.createDayTemplate(
                      dayOfWeek: 3,
                      title: 'Acceleration Skill',
                    )
                    as Ok<WorkoutTemplate>)
                .value;
        await controller.saveBlock(
          ProgramBlockPreset.sportSkillDrill(
            clubId: _clubId,
            workoutTemplateId: day3.id,
            position: 0,
            exerciseId: _exSprint,
          ),
        );

        // Day 4: Mobility/Recovery -> auto-upgrades activeProgram.requiresNonMedicalAck!
        final day4 =
            (await controller.createDayTemplate(
                      dayOfWeek: 4,
                      title: 'Hip & T-Spine Mobility',
                    )
                    as Ok<WorkoutTemplate>)
                .value;
        await controller.saveBlock(
          ProgramBlockPreset.mobilityFlow(
            clubId: _clubId,
            workoutTemplateId: day4.id,
            position: 0,
            exerciseId: _exMobility,
          ),
        );
        expect(
          controller.currentState.activeProgram!.requiresNonMedicalAck,
          isTrue,
        );
        expect(controller.currentState.activeProgram!.version, 2);

        // Day 5: Hybrid (Superset + AMRAP).
        final day5 =
            (await controller.createDayTemplate(
                      dayOfWeek: 5,
                      title: 'Hybrid Mixer',
                    )
                    as Ok<WorkoutTemplate>)
                .value;
        await controller.saveBlock(
          ProgramBlockPreset.superset(
            clubId: _clubId,
            workoutTemplateId: day5.id,
            position: 0,
            primaryExerciseId: _exSquat,
            secondaryExerciseId: _exRow,
          ),
        );
        await controller.saveBlock(
          ProgramBlockPreset.conditioningAmrap(
            clubId: _clubId,
            workoutTemplateId: day5.id,
            position: 1,
            exerciseId: _exRow,
          ),
        );

        expect(controller.currentState.activeWeek!.templates, hasLength(5));
        expect(
          controller.currentState.activeWeek!.requiresNonMedicalBoundary,
          isTrue,
        );

        // Preview Day 1 for Rx (140 kg * 0.80 * 0.90 = 100.8 -> 100.0 kg rounded to 2.5 kg)
        final rxPreview =
            (controller.previewActiveDay(
                      templateId: day1.id,
                      tier: ScalingTier.rx,
                      unit: WeightUnit.kg,
                      oneRepMaxByExerciseId: const <String, double>{
                        _exSquat: 140.0,
                      },
                    )
                    as Ok<ResolvedWorkoutTemplate>)
                .value;
        expect(rxPreview.blocks.single.items.single.computedTargetLoad, 100.0);
        expect(
          rxPreview.blocks.single.items.single.effectiveLoadUnit,
          WeightUnit.kg,
        );

        // Preview Day 1 for Foundations (switches pct_1rm -> rpe_rir)
        final foundPreview =
            (controller.previewActiveDay(
                      templateId: day1.id,
                      tier: ScalingTier.foundations,
                      unit: WeightUnit.kg,
                      oneRepMaxByExerciseId: const <String, double>{
                        _exSquat: 140.0,
                      },
                    )
                    as Ok<ResolvedWorkoutTemplate>)
                .value;
        expect(
          foundPreview.blocks.single.items.single.effectivePrescription,
          isA<RpeRirPrescription>(),
        );

        // Preview Day 4 flags non-medical boundary
        final mobPreview =
            (controller.previewActiveDay(
                      templateId: day4.id,
                      tier: ScalingTier.performance,
                      unit: WeightUnit.kg,
                    )
                    as Ok<ResolvedWorkoutTemplate>)
                .value;
        expect(mobPreview.requiresNonMedicalBoundary, isTrue);
      },
    );

    test(
      'group_coach edits assigned published/draft content without PATCH /programs',
      () async {
        const groupCoach = ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: ClubRole.groupCoach,
          assignedGroupIds: <String>{_groupA},
          groupRoles: <String, GroupRole>{_groupA: GroupRole.coach},
        );
        final programPatches = <String>[];

        final transport = _FakeHttpTransport((req) {
          final path = req.uri.path;
          if (req.method == 'PATCH' && path.endsWith('/programs')) {
            programPatches.add(req.uri.toString());
            return const HttpResponseData(statusCode: 403, body: '{}');
          }
          if (req.method == 'GET' && path.endsWith('/programs')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _programRow(
                  id: _programId,
                  status: 'published',
                  requiresAck: false,
                ),
              ]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/program_assignments')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[_assignmentRow(groupId: _groupA)]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/program_weeks')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[_weekRow()]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/workout_templates')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _templateRow(id: 'tpl-1', dayOfWeek: 1, title: 'Day 1'),
              ]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/workout_blocks')) {
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[jsonDecode(req.body!)]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/block_items')) {
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[jsonDecode(req.body!)]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final controller = ProgramBuilderController(
          repository: SupabaseProgramAuthoringRepository(
            config: _testConfig(),
            transport: transport,
          ),
          sessionContextProvider: () => groupCoach,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(controller.dispose);

        expect(
          await controller.createProgram(
            title: 'Nope',
            category: ProgramCategory.strengthHypertrophy,
          ),
          isA<Err<ProgramTrackSummary>>(),
        );
        expect(
          await controller.assignActiveProgramToGroup(
            groupId: _groupA,
            startsOn: '2026-12-26',
          ),
          isA<Err<ProgramAssignment>>(),
        );

        // Opening assigned published program succeeds and allows adding mobility_flow
        // without attempting a forbidden PATCH /programs.
        expect(
          await controller.openProgram(_programId),
          isA<Ok<ProgramBuilderState>>(),
        );
        final saved = await controller.saveBlock(
          ProgramBlockPreset.mobilityFlow(
            clubId: _clubId,
            workoutTemplateId: 'tpl-1',
            position: 0,
            exerciseId: _exMobility,
          ),
        );
        expect(saved, isA<Ok<WorkoutBlock>>());
        expect(programPatches, isEmpty);
        expect(
          controller.currentState.activeWeek!.requiresNonMedicalBoundary,
          isTrue,
        );
      },
    );

    test(
      'group_coach cannot edit unassigned published program; athlete cannot read draft',
      () {
        const groupCoach = ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: ClubRole.groupCoach,
          assignedGroupIds: <String>{_groupA},
          groupRoles: <String, GroupRole>{_groupA: GroupRole.coach},
        );
        const athlete = ClubSessionContext(
          userId: _athleteId,
          clubId: _clubId,
          role: ClubRole.athlete,
          assignedGroupIds: <String>{_groupA},
          groupRoles: <String, GroupRole>{_groupA: GroupRole.athlete},
        );

        final draft = ProgramTrackSummary.fromJson(
          _programRow(status: 'draft'),
        );
        final published = ProgramTrackSummary.fromJson(
          _programRow(status: 'published'),
        );

        expect(
          ProgramPermissionPolicy.canEditProgramContent(
            groupCoach,
            published,
            assignedGroupIds: const <String>{_groupB},
          ),
          isFalse,
        );
        expect(
          ProgramPermissionPolicy.canEditProgramContent(
            groupCoach,
            draft,
            assignedGroupIds: const <String>{},
          ),
          isTrue,
        );
        expect(
          ProgramPermissionPolicy.canReadProgram(
            athlete,
            draft,
            assignedGroupIds: const <String>{_groupA},
          ),
          isFalse,
        );
        expect(
          ProgramPermissionPolicy.canReadProgram(
            athlete,
            published,
            assignedGroupIds: const <String>{_groupA},
          ),
          isTrue,
        );
        expect(
          ProgramPermissionPolicy.canEditProgramContent(
            athlete,
            published,
            assignedGroupIds: const <String>{_groupA},
          ),
          isFalse,
        );
      },
    );

    test(
      'openProgram selects requested weekId & scaled hold_breath upgrades non-medical ack',
      () async {
        const headCoach = ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: ClubRole.headCoach,
          assignedGroupIds: <String>{},
        );
        var ackPatched = false;
        final transport = _FakeHttpTransport((req) {
          final path = req.uri.path;
          if (req.method == 'GET' && path.endsWith('/programs')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _programRow(
                  id: _programId,
                  status: 'draft',
                  requiresAck: false,
                ),
              ]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/program_assignments')) {
            return const HttpResponseData(statusCode: 200, body: '[]');
          }
          if (req.method == 'GET' && path.endsWith('/program_weeks')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _weekRow(id: 'wk-1', weekNumber: 1),
                _weekRow(id: 'wk-2', weekNumber: 2),
              ]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/workout_templates')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _templateRow(id: 'tpl-w2', dayOfWeek: 1, title: 'Week 2 Day 1'),
              ]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/workout_blocks')) {
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[jsonDecode(req.body!)]),
            );
          }
          if (req.method == 'POST' && path.endsWith('/block_items')) {
            return HttpResponseData(
              statusCode: 201,
              body: jsonEncode(<Object?>[jsonDecode(req.body!)]),
            );
          }
          if (req.method == 'PATCH' && path.endsWith('/programs')) {
            final body = jsonDecode(req.body!) as Map<String, Object?>;
            if (body['requires_non_medical_ack'] == true) {
              ackPatched = true;
            }
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _programRow(
                  id: _programId,
                  status: 'draft',
                  requiresAck: true,
                  version: 2,
                ),
              ]),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final controller = ProgramBuilderController(
          repository: SupabaseProgramAuthoringRepository(
            config: _testConfig(),
            transport: transport,
          ),
          sessionContextProvider: () => headCoach,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(controller.dispose);

        final opened = await controller.openProgram(_programId, weekId: 'wk-2');
        expect(opened, isA<Ok<ProgramBuilderState>>());
        expect(controller.currentState.activeWeek?.week.id, 'wk-2');

        final savedBlock = await controller.saveBlock(
          ProgramBlockPreset.strengthStraightSets(
            clubId: _clubId,
            workoutTemplateId: 'tpl-w2',
            position: 0,
            exerciseId: _exSquat,
            scalingVariants: const <ScalingTier, TierScalingOverride>{
              ScalingTier.foundations: TierScalingOverride(
                prescriptionType: PrescriptionType.holdBreath,
                prescriptionPatch: <String, Object?>{
                  'sets': 2,
                  'hold_sec': 45,
                  'unilateral': true,
                },
              ),
            },
          ),
        );
        expect(savedBlock, isA<Ok<WorkoutBlock>>());
        expect(ackPatched, isTrue);
        expect(
          controller.currentState.activeProgram?.requiresNonMedicalAck,
          isTrue,
        );
      },
    );
  });

  group('SupabaseProgramPublishGateway', () {
    test('parses 200 OK publish response and deduplicates group_ids', () async {
      final transport = _FakeHttpTransport((req) {
        expect(req.method, 'POST');
        expect(req.uri.path, '/functions/v1/publish-program-week');
        final body = jsonDecode(req.body!) as Map<String, Object?>;
        expect(body['group_ids'], <String>[_groupA, _groupB]);
        expect(body['expected_version'], 1);
        expect(body['acknowledge_non_medical'], isTrue);
        return HttpResponseData(
          statusCode: 200,
          body: jsonEncode(<String, Object?>{
            'program_id': _programId,
            'program_week_id': _weekId,
            'club_id': _clubId,
            'status': 'published',
            'version': 2,
            'requires_non_medical_ack': true,
            'published_template_count': 5,
            'assigned_group_ids': <String>[_groupA, _groupB],
            'published_at': '2026-12-26T18:00:00Z',
          }),
        );
      });

      final gateway = SupabaseProgramPublishGateway(
        config: _testConfig(),
        transport: transport,
      );
      final res = await gateway.publishProgramWeek(
        accessToken: 'jwt-head',
        clubId: _clubId,
        programId: _programId,
        programWeekId: _weekId,
        expectedVersion: 1,
        groupIds: const <String>[_groupA, _groupA, _groupB],
        startsOn: '2026-12-26',
        acknowledgeNonMedical: true,
      );

      expect(res, isA<Ok<PublishWeekResult>>());
      final result = (res as Ok<PublishWeekResult>).value;
      expect(result.status, ProgramStatus.published);
      expect(result.version, 2);
      expect(result.requiresNonMedicalAck, isTrue);
      expect(result.publishedTemplateCount, 5);
      expect(result.assignedGroupIds, <String>[_groupA, _groupB]);
    });

    test(
      'maps 409 conflict, 422 ack required, 403 forbidden & validates inputs',
      () async {
        for (final entry in <(int, String, Type)>[
          (409, 'VERSION_CONFLICT', ConflictFailure),
          (422, 'NON_MEDICAL_ACK_REQUIRED', ValidationFailure),
          (403, 'FORBIDDEN', AuthorizationFailure),
        ]) {
          final gateway = SupabaseProgramPublishGateway(
            config: _testConfig(),
            transport: _FakeHttpTransport(
              (_) => HttpResponseData(
                statusCode: entry.$1,
                body: jsonEncode(<String, Object?>{
                  'error': 'publish error',
                  'code': entry.$2,
                }),
              ),
            ),
          );
          final res = await gateway.publishProgramWeek(
            accessToken: 'jwt-head',
            clubId: _clubId,
            programId: _programId,
            programWeekId: _weekId,
            expectedVersion: 1,
            groupIds: const <String>[_groupA],
            startsOn: '2026-12-26',
          );
          expect(res, isA<Err<PublishWeekResult>>());
          final failure = (res as Err<PublishWeekResult>).failure;
          expect(failure.runtimeType, entry.$3);
          expect(failure.code, entry.$2);
        }

        final noNetworkGateway = SupabaseProgramPublishGateway(
          config: _testConfig(),
          transport: _FakeHttpTransport(
            (_) => fail('Must validate client-side before network call'),
          ),
        );
        expect(
          await noNetworkGateway.publishProgramWeek(
            accessToken: '  ',
            clubId: _clubId,
            programId: _programId,
            programWeekId: _weekId,
            expectedVersion: 1,
            groupIds: const <String>[_groupA],
            startsOn: '2026-12-26',
          ),
          isA<Err<PublishWeekResult>>(),
        );
        expect(
          await noNetworkGateway.publishProgramWeek(
            accessToken: 'jwt-head',
            clubId: _clubId,
            programId: _programId,
            programWeekId: _weekId,
            expectedVersion: 1,
            groupIds: const <String>[],
            startsOn: '2026-12-26',
          ),
          isA<Err<PublishWeekResult>>(),
        );
        expect(
          await noNetworkGateway.publishProgramWeek(
            accessToken: 'jwt-head',
            clubId: _clubId,
            programId: _programId,
            programWeekId: _weekId,
            expectedVersion: 1,
            groupIds: const <String>[_groupA],
            startsOn: '2026-12-26',
            endsOn: '2026-12-20',
          ),
          isA<Err<PublishWeekResult>>(),
        );
      },
    );

    test(
      'ProgramBuilderController.publishActiveWeek updates state, handles 409/422/403, and gates group_coach',
      () async {
        var activeRole = ClubRole.headCoach;
        final ctxProvider = () => ClubSessionContext(
          userId: _coachId,
          clubId: _clubId,
          role: activeRole,
          assignedGroupIds: const <String>{_groupA},
          groupRoles: const <String, GroupRole>{_groupA: GroupRole.coach},
        );
        var nextStatusCode = 200;
        var nextErrorCode = '';
        var gatewayCalls = 0;

        final transport = _FakeHttpTransport((req) {
          final path = req.uri.path;
          if (req.method == 'GET' && path.endsWith('/programs')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _programRow(id: _programId, status: 'draft', version: 1),
              ]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/program_assignments')) {
            return const HttpResponseData(statusCode: 200, body: '[]');
          }
          if (req.method == 'GET' && path.endsWith('/program_weeks')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[_weekRow()]),
            );
          }
          if (req.method == 'GET' && path.endsWith('/workout_templates')) {
            return HttpResponseData(
              statusCode: 200,
              body: jsonEncode(<Object?>[
                _templateRow(id: 'tpl-1', dayOfWeek: 1, title: 'Day 1'),
              ]),
            );
          }
          if (req.method == 'POST' &&
              path.endsWith('/functions/v1/publish-program-week')) {
            gatewayCalls++;
            if (nextStatusCode == 200) {
              return HttpResponseData(
                statusCode: 200,
                body: jsonEncode(<String, Object?>{
                  'program_id': _programId,
                  'program_week_id': _weekId,
                  'club_id': _clubId,
                  'status': 'published',
                  'version': 2,
                  'requires_non_medical_ack': true,
                  'published_template_count': 1,
                  'assigned_group_ids': <String>[_groupA, _groupB],
                  'published_at': '2026-12-26T18:30:00Z',
                }),
              );
            }
            return HttpResponseData(
              statusCode: nextStatusCode,
              body: jsonEncode(<String, Object?>{
                'error': 'error $nextErrorCode',
                'code': nextErrorCode,
              }),
            );
          }
          return const HttpResponseData(statusCode: 404, body: '{}');
        });

        final controller = ProgramBuilderController(
          repository: SupabaseProgramAuthoringRepository(
            config: _testConfig(),
            transport: transport,
          ),
          publishGateway: SupabaseProgramPublishGateway(
            config: _testConfig(),
            transport: transport,
          ),
          sessionContextProvider: ctxProvider,
          accessTokenProvider: () => 'jwt',
        );
        addTearDown(controller.dispose);

        expect(
          await controller.openProgram(_programId),
          isA<Ok<ProgramBuilderState>>(),
        );

        // group_coach is blocked locally before network call
        activeRole = ClubRole.groupCoach;
        final forbiddenLocal = await controller.publishActiveWeek(
          groupIds: const <String>[_groupA],
          startsOn: '2026-12-26',
        );
        expect(forbiddenLocal, isA<Err<PublishWeekResult>>());
        expect(
          (forbiddenLocal as Err<PublishWeekResult>).failure,
          isA<AuthorizationFailure>(),
        );
        expect(gatewayCalls, 0);

        // head_coach success updates program status, version, ack & assignments
        activeRole = ClubRole.headCoach;
        final ok = await controller.publishActiveWeek(
          groupIds: const <String>[_groupA, _groupB],
          startsOn: '2026-12-26',
          acknowledgeNonMedical: true,
        );
        expect(ok, isA<Ok<PublishWeekResult>>());
        expect(
          controller.currentState.activeProgram?.status,
          ProgramStatus.published,
        );
        expect(controller.currentState.activeProgram?.version, 2);
        expect(
          controller.currentState.activeProgram?.requiresNonMedicalAck,
          isTrue,
        );
        expect(controller.currentState.activeWeek?.assignedGroupIds, <String>{
          _groupA,
          _groupB,
        });

        // Error propagation for 409, 422, 403
        for (final entry in <(int, String, Type)>[
          (409, 'VERSION_CONFLICT', ConflictFailure),
          (422, 'NON_MEDICAL_ACK_REQUIRED', ValidationFailure),
          (403, 'FORBIDDEN', AuthorizationFailure),
        ]) {
          nextStatusCode = entry.$1;
          nextErrorCode = entry.$2;
          final err = await controller.publishActiveWeek(
            groupIds: const <String>[_groupA],
            startsOn: '2026-12-26',
          );
          expect(err, isA<Err<PublishWeekResult>>());
          final failure = (err as Err<PublishWeekResult>).failure;
          expect(failure.runtimeType, entry.$3);
          expect(controller.currentState.lastError?.code, entry.$2);
        }
      },
    );
  });
}
