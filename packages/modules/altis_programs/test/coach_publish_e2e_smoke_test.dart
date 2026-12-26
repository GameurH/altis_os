import 'dart:convert';
import 'dart:io';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_sync/altis_sync.dart';
import 'package:test/test.dart';

// Deterministic UUIDs matching `supabase/seed.sql` (Apex Hybrid Athletic Club).
const String _apexClubId = '01940000-0000-7000-8000-000000000001';
const String _groupCompId = '01940000-0000-7000-8000-000000000101';
const String _groupFoundId = '01940000-0000-7000-8000-000000000102';
const String _exSquatId = '01940000-0000-7000-8000-000000001001';
const String _exRowId = '01940000-0000-7000-8000-000000001002';
const String _exSprintId = '01940000-0000-7000-8000-000000001003';
const String _exMobilityId = '01940000-0000-7000-8000-000000001004';

/// In-process simulator mirroring PostgREST + `publish-program-week` + RLS
/// when live Supabase env vars are absent during offline `melos run check`.
final class _InProcessPublishSimulator implements SupabaseHttpTransport {
  _InProcessPublishSimulator({
    required this.coachJwt,
    required this.athleteJwt,
    required this.otherClubJwt,
  });

  final String coachJwt;
  final String athleteJwt;
  final String otherClubJwt;

  final Map<String, Map<String, Object?>> _programs = {};
  final Map<String, Map<String, Object?>> _weeks = {};
  final Map<String, Map<String, Object?>> _assignments = {};
  final Map<String, Map<String, Object?>> _templates = {};
  final Map<String, Map<String, Object?>> _blocks = {};
  final Map<String, Map<String, Object?>> _items = {};
  final Map<String, Map<String, Object?>> _exercises = {
    _exSquatId: {
      'id': _exSquatId,
      'club_id': null,
      'name': 'Back Squat',
      'movement_pattern': 'knee_dominant',
      'equipment': ['barbell'],
      'cues': {'schema_v': 1, 'bullets': <String>[]},
      'is_recovery_movement': false,
      'updated_at': '2026-12-26T10:00:00.000000Z',
    },
    _exRowId: {
      'id': _exRowId,
      'club_id': null,
      'name': 'Concept2 Row',
      'movement_pattern': 'erg_conditioning',
      'equipment': ['rower'],
      'cues': {'schema_v': 1, 'bullets': <String>[]},
      'is_recovery_movement': false,
      'updated_at': '2026-12-26T10:00:00.000000Z',
    },
    _exSprintId: {
      'id': _exSprintId,
      'club_id': null,
      'name': '10m Falling Start Sprint',
      'movement_pattern': 'acceleration',
      'equipment': ['turf'],
      'cues': {'schema_v': 1, 'bullets': <String>[]},
      'is_recovery_movement': false,
      'updated_at': '2026-12-26T10:00:00.000000Z',
    },
    _exMobilityId: {
      'id': _exMobilityId,
      'club_id': null,
      'name': '90/90 Hip Switch',
      'movement_pattern': 'mobility_flow',
      'equipment': ['mat'],
      'cues': {'schema_v': 1, 'bullets': <String>[]},
      'is_recovery_movement': true,
      'updated_at': '2026-12-26T10:00:00.000000Z',
    },
  };

  @override
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) async {
    final auth = headers['authorization'] ?? '';
    final isCoach = auth == 'Bearer $coachJwt';
    final isAthlete = auth == 'Bearer $athleteJwt';
    final isOther = auth == 'Bearer $otherClubJwt';
    if (!isCoach && !isAthlete && !isOther) {
      return const HttpResponseData(statusCode: 401, body: '{"error":"401"}');
    }

    final path = uri.path;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    if (method == 'POST' &&
        path.endsWith('/functions/v1/publish-program-week')) {
      if (!isCoach) {
        return const HttpResponseData(
          statusCode: 403,
          body: '{"error":"Forbidden","code":"FORBIDDEN"}',
        );
      }
      final req = jsonDecode(body!) as Map<String, Object?>;
      final programId = req['program_id']! as String;
      final weekId = req['program_week_id']! as String;
      final expectedVersion = req['expected_version']! as int;
      final groupIds = (req['group_ids']! as List<Object?>).cast<String>();
      final ack = req['acknowledge_non_medical'] == true;
      final program = _programs[programId];
      if (program == null) {
        return const HttpResponseData(
          statusCode: 404,
          body: '{"error":"Not found","code":"NOT_FOUND"}',
        );
      }
      if (program['version'] != expectedVersion) {
        return const HttpResponseData(
          statusCode: 409,
          body: '{"error":"Version conflict","code":"VERSION_CONFLICT"}',
        );
      }
      final weekTemplates = _templates.values
          .where((t) => t['program_week_id'] == weekId)
          .toList();
      final requiresAck =
          program['category'] == 'mobility_recovery' ||
          weekTemplates.any((t) {
            final tBlocks = _blocks.values.where(
              (b) => b['workout_template_id'] == t['id'],
            );
            return tBlocks.any(
              (b) =>
                  b['block_type'] == 'mobility_flow' ||
                  _items.values
                      .where((i) => i['workout_block_id'] == b['id'])
                      .any((i) => i['prescription_type'] == 'hold_breath'),
            );
          });
      if (requiresAck && !ack && program['requires_non_medical_ack'] != true) {
        return const HttpResponseData(
          statusCode: 422,
          body:
              '{"error":"Non-medical acknowledgement required","code":"NON_MEDICAL_ACK_REQUIRED"}',
        );
      }
      final newVersion = expectedVersion + 1;
      program['version'] = newVersion;
      program['status'] = 'published';
      program['requires_non_medical_ack'] =
          (program['requires_non_medical_ack'] == true) || ack;
      program['updated_at'] = nowIso;
      for (final gid in groupIds) {
        _assignments['$programId:$gid'] = {
          'id': UuidV7.generate(),
          'club_id': _apexClubId,
          'program_id': programId,
          'group_id': gid,
          'starts_on': req['starts_on'],
          'active_week_offset': 0,
          'updated_at': nowIso,
        };
      }
      for (final t in weekTemplates) {
        t['updated_at'] = nowIso;
      }
      return HttpResponseData(
        statusCode: 200,
        body: jsonEncode({
          'program_id': programId,
          'program_week_id': weekId,
          'club_id': _apexClubId,
          'status': 'published',
          'version': newVersion,
          'requires_non_medical_ack': program['requires_non_medical_ack'],
          'published_template_count': weekTemplates.length,
          'assigned_group_ids': groupIds,
          'published_at': nowIso,
        }),
      );
    }

    if (method == 'POST' && path.endsWith('/programs')) {
      final raw = jsonDecode(body!) as Map<String, Object?>;
      final id = (raw['id'] as String?) ?? UuidV7.generate();
      final row = <String, Object?>{
        ...raw,
        'id': id,
        'version': raw['version'] ?? 1,
        'status': raw['status'] ?? 'draft',
        'requires_non_medical_ack': raw['requires_non_medical_ack'] ?? false,
        'updated_at': nowIso,
      };
      _programs[id] = row;
      return HttpResponseData(statusCode: 201, body: jsonEncode([row]));
    }
    if (method == 'POST' && path.endsWith('/program_weeks')) {
      final raw = jsonDecode(body!) as Map<String, Object?>;
      final id = (raw['id'] as String?) ?? UuidV7.generate();
      final row = <String, Object?>{...raw, 'id': id, 'updated_at': nowIso};
      _weeks[id] = row;
      return HttpResponseData(statusCode: 201, body: jsonEncode([row]));
    }
    if (method == 'POST' && path.endsWith('/workout_templates')) {
      final raw = jsonDecode(body!) as Map<String, Object?>;
      final id = (raw['id'] as String?) ?? UuidV7.generate();
      final row = <String, Object?>{
        ...raw,
        'id': id,
        'version': raw['version'] ?? 1,
        'updated_at': nowIso,
      };
      _templates[id] = row;
      return HttpResponseData(statusCode: 201, body: jsonEncode([row]));
    }
    if (method == 'POST' && path.endsWith('/workout_blocks')) {
      final raw = jsonDecode(body!) as Map<String, Object?>;
      final id = (raw['id'] as String?) ?? UuidV7.generate();
      final row = <String, Object?>{...raw, 'id': id, 'updated_at': nowIso};
      _blocks[id] = row;
      return HttpResponseData(statusCode: 201, body: jsonEncode([row]));
    }
    if (method == 'POST' && path.endsWith('/block_items')) {
      final raw = jsonDecode(body!) as Map<String, Object?>;
      final id = (raw['id'] as String?) ?? UuidV7.generate();
      final row = <String, Object?>{...raw, 'id': id, 'updated_at': nowIso};
      _items[id] = row;
      return HttpResponseData(statusCode: 201, body: jsonEncode([row]));
    }

    if (method == 'GET' && path.endsWith('/workout_templates')) {
      if (isOther) {
        return const HttpResponseData(statusCode: 200, body: '[]');
      }
      final hydrated = _templates.values.map((t) {
        final week = _weeks[t['program_week_id']]!;
        final program = _programs[week['program_id']]!;
        final blocks = _blocks.values
            .where((b) => b['workout_template_id'] == t['id'])
            .map(
              (b) => {
                ...b,
                'block_items': _items.values
                    .where((i) => i['workout_block_id'] == b['id'])
                    .toList(),
              },
            )
            .toList();
        return {
          ...t,
          'workout_blocks': blocks,
          'program_weeks': {...week, 'programs': program},
        };
      }).toList();
      return HttpResponseData(statusCode: 200, body: jsonEncode(hydrated));
    }

    if (method == 'GET' && path.endsWith('/exercises')) {
      return HttpResponseData(
        statusCode: 200,
        body: jsonEncode(_exercises.values.toList()),
      );
    }

    if (method == 'GET' && path.endsWith('/athlete_benchmarks')) {
      return const HttpResponseData(statusCode: 200, body: '[]');
    }

    return const HttpResponseData(statusCode: 404, body: '{}');
  }
}

void main() {
  test(
    'M02 Publish-to-Drift E2E: 5-day hybrid publish, 422 non-medical guard, 409 conflict, <3s hydrated pull & 0 cross-club reads',
    () async {
      final env = Platform.environment;
      final envUrl = env['SUPABASE_URL'];
      final envKey = env['SUPABASE_PUBLISHABLE_KEY'];
      final envCoachJwt = env['SMOKE_COACH_JWT'];
      final envCoachId = env['SMOKE_COACH_ID'];
      final envAthleteJwt = env['SMOKE_ATHLETE_JWT'];
      final envAthleteId = env['SMOKE_ATHLETE_ID'];
      final envOtherJwt = env['SMOKE_OTHER_CLUB_JWT'];
      final envOtherId = env['SMOKE_OTHER_ATHLETE_ID'];

      final isLiveMode =
          envUrl != null &&
          envUrl.isNotEmpty &&
          envKey != null &&
          envKey.isNotEmpty &&
          envCoachJwt != null &&
          envCoachJwt.isNotEmpty &&
          envCoachId != null &&
          envCoachId.isNotEmpty &&
          envAthleteJwt != null &&
          envAthleteJwt.isNotEmpty &&
          envAthleteId != null &&
          envAthleteId.isNotEmpty &&
          envOtherJwt != null &&
          envOtherJwt.isNotEmpty;

      final config = isLiveMode
          ? SupabaseEnvConfig.validated(url: envUrl, publishableKey: envKey)
          : SupabaseEnvConfig.validated(
              url: 'http://127.0.0.1:54321',
              publishableKey: 'sb_publishable_local_smoke',
            );
      final coachJwt = isLiveMode ? envCoachJwt : 'jwt-coach';
      final coachId = isLiveMode
          ? envCoachId
          : '01940000-0000-7000-8000-000000009101';
      final athleteJwt = isLiveMode ? envAthleteJwt : 'jwt-athlete';
      final athleteId = isLiveMode
          ? envAthleteId
          : '01940000-0000-7000-8000-000000009102';
      final otherClubJwt = isLiveMode ? envOtherJwt : 'jwt-other';
      final otherAthleteId = (envOtherId != null && envOtherId.isNotEmpty)
          ? envOtherId
          : '01940000-0000-7000-8000-000000009103';

      final httpTransport = isLiveMode
          ? DartIoSupabaseHttpTransport()
          : _InProcessPublishSimulator(
              coachJwt: coachJwt,
              athleteJwt: athleteJwt,
              otherClubJwt: otherClubJwt,
            );

      final coachCtx = ClubSessionContext(
        userId: coachId,
        clubId: _apexClubId,
        role: ClubRole.headCoach,
        assignedGroupIds: const {_groupCompId, _groupFoundId},
      );
      final programRepo = SupabaseProgramAuthoringRepository(
        config: config,
        transport: httpTransport,
      );
      final publishGateway = SupabaseProgramPublishGateway(
        config: config,
        transport: httpTransport,
      );
      final controller = ProgramBuilderController(
        repository: programRepo,
        publishGateway: publishGateway,
        sessionContextProvider: () => coachCtx,
        accessTokenProvider: () => coachJwt,
      );
      addTearDown(controller.dispose);

      // 1. Create fresh periodized_hybrid draft program + Week 1
      final progRes = await controller.createProgram(
        title: 'M02 E2E Hybrid Week',
        category: ProgramCategory.periodizedHybrid,
        description:
            '5-day multi-category publish-to-Drift verification track.',
        requiresNonMedicalAck: false,
      );
      expect(progRes, isA<Ok<ProgramTrackSummary>>());
      final program = (progRes as Ok<ProgramTrackSummary>).value;
      final initialVersion = program.version;

      final weekRes = await controller.addWeek(
        weekNumber: 1,
        phaseLabel: 'M02 E2E Week',
        deloadFactor: 1.0,
      );
      expect(weekRes, isA<Ok<ProgramWeek>>());
      final week = (weekRes as Ok<ProgramWeek>).value;

      // 2. Author 5-day multi-category week (Mon..Fri)
      final daySpecs = <(int, String, WorkoutBlock Function(String tplId))>[
        (
          1,
          'Day 1 Lower Strength',
          (tplId) => ProgramBlockPreset.strengthStraightSets(
            clubId: _apexClubId,
            workoutTemplateId: tplId,
            position: 0,
            exerciseId: _exSquatId,
            scalingVariants: const {
              ScalingTier.foundations: TierScalingOverride(
                prescriptionType: PrescriptionType.rpeRir,
                prescriptionPatch: {
                  'sets': 3,
                  'reps_min': 8,
                  'reps_max': 8,
                  'target_rpe': 7.0,
                },
              ),
            },
          ),
        ),
        (
          2,
          'Day 2 Aerobic EMOM',
          (tplId) => ProgramBlockPreset.conditioningEmom(
            clubId: _apexClubId,
            workoutTemplateId: tplId,
            position: 0,
            exerciseId: _exRowId,
          ),
        ),
        (
          3,
          'Day 3 Acceleration Skill',
          (tplId) => ProgramBlockPreset.sportSkillDrill(
            clubId: _apexClubId,
            workoutTemplateId: tplId,
            position: 0,
            exerciseId: _exSprintId,
          ),
        ),
        (
          4,
          'Day 4 For Time Row',
          (tplId) => ProgramBlockPreset.conditioningForTime(
            clubId: _apexClubId,
            workoutTemplateId: tplId,
            position: 0,
            exerciseId: _exRowId,
          ),
        ),
        (
          5,
          'Day 5 Mobility Flow',
          (tplId) => ProgramBlockPreset.mobilityFlow(
            clubId: _apexClubId,
            workoutTemplateId: tplId,
            position: 0,
            exerciseId: _exMobilityId,
          ),
        ),
      ];

      for (final (day, title, buildBlock) in daySpecs) {
        final tplRes = await controller.createDayTemplate(
          dayOfWeek: day,
          title: title,
          estimatedMinutes: 50,
        );
        expect(tplRes, isA<Ok<WorkoutTemplate>>());
        final tpl = (tplRes as Ok<WorkoutTemplate>).value;
        final block = buildBlock(tpl.id);

        if (day == 5) {
          // Save Day 5 directly via repository so programs.requires_non_medical_ack
          // stays false on the server before calling publish-program-week.
          expect(
            await programRepo.upsertWorkoutBlock(
              accessToken: coachJwt,
              clubId: _apexClubId,
              block: block,
            ),
            isA<Ok<WorkoutBlock>>(),
          );
          for (final item in block.items) {
            expect(
              await programRepo.upsertBlockItem(
                accessToken: coachJwt,
                clubId: _apexClubId,
                item: item,
              ),
              isA<Ok<BlockItem>>(),
            );
          }
        } else {
          expect(await controller.saveBlock(block), isA<Ok<WorkoutBlock>>());
        }
      }

      // 3. Unacknowledged publish MUST fail with 422 NON_MEDICAL_ACK_REQUIRED
      final missingAckRes = await controller.publishActiveWeek(
        groupIds: const [_groupCompId, _groupFoundId],
        startsOn: '2026-12-26',
        acknowledgeNonMedical: false,
      );
      expect(missingAckRes, isA<Err<PublishWeekResult>>());
      final missingAckErr = (missingAckRes as Err<PublishWeekResult>).failure;
      expect(missingAckErr, isA<ValidationFailure>());
      expect(missingAckErr.code, 'NON_MEDICAL_ACK_REQUIRED');

      // 4. Publish 5-day hybrid week for 2 Training Groups
      final publishRes = await controller.publishActiveWeek(
        groupIds: const [_groupCompId, _groupFoundId],
        startsOn: '2026-12-26',
        acknowledgeNonMedical: true,
      );
      expect(publishRes, isA<Ok<PublishWeekResult>>());
      final published = (publishRes as Ok<PublishWeekResult>).value;
      expect(published.status, ProgramStatus.published);
      expect(published.version, initialVersion + 1);
      expect(published.publishedTemplateCount, 5);
      expect(published.assignedGroupIds.toSet(), {_groupCompId, _groupFoundId});
      expect(published.requiresNonMedicalAck, isTrue);

      // 5. Concurrent stale-version publish MUST fail with 409 VERSION_CONFLICT
      final staleRes = await publishGateway.publishProgramWeek(
        accessToken: coachJwt,
        clubId: _apexClubId,
        programId: program.id,
        programWeekId: week.id,
        expectedVersion: initialVersion,
        groupIds: const [_groupCompId],
        startsOn: '2026-12-26',
        acknowledgeNonMedical: true,
      );
      expect(staleRes, isA<Err<PublishWeekResult>>());
      final staleErr = (staleRes as Err<PublishWeekResult>).failure;
      expect(staleErr, isA<ConflictFailure>());
      expect(staleErr.code, 'VERSION_CONFLICT');

      // 6. Athlete pulls hydrated published week into fresh Drift cache in <3s
      final athleteDb = AltisLocalDatabase.inMemory();
      final athletePuller = WatermarkDeltaPuller(
        database: athleteDb,
        config: config,
        accessTokenProvider: () => athleteJwt,
        transport: httpTransport,
      );

      final stopwatch = Stopwatch()..start();
      final pullRes = await athletePuller.pullClubDeltas(
        clubId: _apexClubId,
        athleteId: athleteId,
      );
      stopwatch.stop();
      expect(pullRes, isA<Ok<int>>());
      expect(
        stopwatch.elapsedMilliseconds,
        lessThan(3000),
        reason:
            'Published week must sync into Drift in <3s (took ${stopwatch.elapsedMilliseconds}ms)',
      );

      final cachedTemplates = await athleteDb.getCachedWorkoutTemplates(
        _apexClubId,
      );
      final weekTemplates =
          cachedTemplates.where((t) => t.programWeekId == week.id).toList()
            ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
      expect(weekTemplates.length, 5);
      for (final tpl in weekTemplates) {
        expect(tpl.category, ProgramCategory.periodizedHybrid);
        expect(tpl.blocks, isNotEmpty);
        expect(tpl.blocks.first.items, isNotEmpty);
      }

      // Day 1 Foundations scaling resolves offline to RpeRirPrescription
      final day1Resolved = ScalingResolver.resolveTemplate(
        template: weekTemplates.first,
        tier: ScalingTier.foundations,
        unit: WeightUnit.kg,
      );
      expect(
        day1Resolved.blocks.first.items.first.effectivePrescription,
        isA<RpeRirPrescription>(),
      );

      // Day 5 Mobility preserves non-medical boundary offline
      expect(weekTemplates.last.requiresNonMedicalBoundary, isTrue);
      await athleteDb.close();

      // 7. Isolated other-club athlete receives 0 Apex templates under RLS
      final otherDb = AltisLocalDatabase.inMemory();
      addTearDown(otherDb.close);
      final otherPuller = WatermarkDeltaPuller(
        database: otherDb,
        config: config,
        accessTokenProvider: () => otherClubJwt,
        transport: httpTransport,
      );
      final otherPullRes = await otherPuller.pullClubDeltas(
        clubId: _apexClubId,
        athleteId: otherAthleteId,
      );
      expect(
        otherPullRes,
        isA<Ok<int>>(),
        reason: 'Expected Ok<int>, got $otherPullRes',
      );
      final leakedTemplates = await otherDb.getCachedWorkoutTemplates(
        _apexClubId,
      );
      expect(leakedTemplates, isEmpty);
    },
  );
}
