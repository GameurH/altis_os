import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_coach/app/di.dart';
import 'package:altis_coach/features/programs/tier_preview_panel.dart';
import 'package:altis_coach/main.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const String _clubId = 'club-1';
const String _groupA = 'grp-comp';
const String _groupB = 'grp-found';
const String _athleteA = 'ath-alex';
const String _coachId = 'coach-head';
const String _groupCoachId = 'coach-grp';
const String _exGlobalSquat = 'ex-global-squat';
const String _exClubSled = 'ex-club-sled';
const String _exMobility = 'ex-mobility-hip';

final class _FakeAuthRepo implements AuthSessionRepository {
  _FakeAuthRepo(this._context, this._session);

  final ClubSessionContext _context;
  AuthTokens? _session;

  @override
  AuthTokens? currentSession() => _session;

  @override
  Future<Result<AuthTokens>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (password == 'wrong') {
      return const Err(
        AuthorizationFailure(
          'Invalid login credentials',
          code: 'INVALID_CREDENTIALS',
        ),
      );
    }
    final tokens = AuthTokens(
      accessToken: 'jwt-signed-in',
      userId: _context.userId,
      email: email,
    );
    _session = tokens;
    return Ok(tokens);
  }

  @override
  Future<Result<ClubSessionContext>> hydrateClubContext({
    required AuthTokens session,
    String? preferredClubId,
  }) async => Ok(_context);

  @override
  Future<void> signOut() async {
    _session = null;
  }
}

final class _FakeInviteGateway implements ClubInviteGateway {
  final List<(String email, ClubRole role, String? groupId)> sentInvites = [];

  @override
  Future<Result<CreatedClubInvite>> createInvite({
    required String accessToken,
    required String clubId,
    required String email,
    required ClubRole role,
    String? groupId,
    int expiresInHours = 72,
  }) async {
    sentInvites.add((email, role, groupId));
    return Ok(
      CreatedClubInvite(
        inviteId: 'inv-1',
        clubId: clubId,
        email: email,
        role: role,
        groupId: groupId,
        expiresAt: DateTime.utc(2026, 12, 29),
        inviteToken: 'tok-123',
      ),
    );
  }

  @override
  Future<Result<AcceptedClubInvite>> acceptInvite({
    required String accessToken,
    required String inviteToken,
  }) async => const Err(AuthorizationFailure('Unused', code: 'UNUSED'));
}

final class _FakeClubRosterRepo implements ClubRosterRepository {
  _FakeClubRosterRepo()
    : groups = [
        const TrainingGroupSummary(
          id: _groupA,
          clubId: _clubId,
          name: 'Competition Squad',
          disciplineTag: 'hybrid',
          supportedTiers: ScalingTier.values,
        ),
        const TrainingGroupSummary(
          id: _groupB,
          clubId: _clubId,
          name: 'Foundations Strength',
          disciplineTag: 'strength',
          supportedTiers: [ScalingTier.performance, ScalingTier.foundations],
        ),
      ],
      rosterByGroup = {
        _groupA: [
          const GroupMemberRecord(
            id: 'gm-1',
            clubId: _clubId,
            groupId: _groupA,
            userId: _athleteA,
            groupRole: GroupRole.athlete,
            assignedTier: ScalingTier.performance,
          ),
        ],
        _groupB: const [],
      };

  final List<TrainingGroupSummary> groups;
  final Map<String, List<GroupMemberRecord>> rosterByGroup;
  ScalingTier? lastUpdatedTier;

  @override
  Future<Result<ClubProfile>> fetchClub({
    required String accessToken,
    required String clubId,
  }) async => const Ok(
    ClubProfile(
      id: _clubId,
      slug: 'altis-hq',
      name: 'ALTIS HQ Club',
      disciplineProfile: 'multi_discipline_sc_hybrid',
      defaultUnit: WeightUnit.kg,
    ),
  );

  @override
  Future<Result<List<TrainingGroupSummary>>> listTrainingGroups({
    required String accessToken,
    required String clubId,
    bool includeArchived = false,
  }) async => Ok(
    groups
        .where((g) => includeArchived || !g.isArchived)
        .toList(growable: false),
  );

  @override
  Future<Result<TrainingGroupSummary>> createTrainingGroup({
    required String accessToken,
    required String clubId,
    required String name,
    required String disciplineTag,
    List<ScalingTier> supportedTiers = ScalingTier.values,
  }) async {
    final created = TrainingGroupSummary(
      id: 'grp-${groups.length + 1}',
      clubId: clubId,
      name: name,
      disciplineTag: disciplineTag,
      supportedTiers: supportedTiers,
    );
    groups.add(created);
    return Ok(created);
  }

  @override
  Future<Result<TrainingGroupSummary>> updateTrainingGroup({
    required String accessToken,
    required String clubId,
    required String groupId,
    String? name,
    String? disciplineTag,
    bool? isArchived,
  }) async {
    final idx = groups.indexWhere((g) => g.id == groupId);
    final current = groups[idx];
    final updated = TrainingGroupSummary(
      id: current.id,
      clubId: current.clubId,
      name: name ?? current.name,
      disciplineTag: disciplineTag ?? current.disciplineTag,
      supportedTiers: current.supportedTiers,
      isArchived: isArchived ?? current.isArchived,
    );
    groups[idx] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<List<GroupMemberRecord>>> listGroupRoster({
    required String accessToken,
    required String clubId,
    required String groupId,
  }) async => Ok(rosterByGroup[groupId] ?? const <GroupMemberRecord>[]);

  @override
  Future<Result<GroupMemberRecord>> upsertGroupMember({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
    required GroupRole groupRole,
    ScalingTier assignedTier = ScalingTier.performance,
  }) async => const Err(ValidationFailure('Unused', code: 'UNUSED'));

  @override
  Future<Result<GroupMemberRecord>> updateAthleteTier({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
    required ScalingTier assignedTier,
  }) async {
    lastUpdatedTier = assignedTier;
    final list = rosterByGroup[groupId]!;
    final idx = list.indexWhere((m) => m.userId == userId);
    final current = list[idx];
    final updated = GroupMemberRecord(
      id: current.id,
      clubId: current.clubId,
      groupId: current.groupId,
      userId: current.userId,
      groupRole: current.groupRole,
      assignedTier: assignedTier,
    );
    list[idx] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<void>> removeGroupMember({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
  }) async => const Ok(null);
}

final class _FakeExerciseRepo implements ExerciseLibraryRepository {
  _FakeExerciseRepo()
    : items = [
        const ExerciseItem(
          id: _exGlobalSquat,
          clubId: null,
          name: 'Back Squat',
          movementPattern: 'squat',
          equipment: ['barbell', 'rack'],
          cues: ExerciseCues(bullets: ['Brace trunk']),
        ),
        const ExerciseItem(
          id: _exClubSled,
          clubId: _clubId,
          name: 'Heavy Sled Push',
          movementPattern: 'locomotion',
          equipment: ['sled'],
          cues: ExerciseCues(bullets: ['Low shin angle']),
        ),
        const ExerciseItem(
          id: _exMobility,
          clubId: _clubId,
          name: '90/90 Hip Switch',
          movementPattern: 'mobility',
          equipment: ['mat'],
          isRecoveryMovement: true,
        ),
      ];

  final List<ExerciseItem> items;

  @override
  Future<Result<List<ExerciseItem>>> listExercises({
    required String accessToken,
    required String clubId,
    String? searchQuery,
    String? movementPattern,
    bool? recoveryOnly,
  }) async {
    final query = (searchQuery ?? '').trim().toLowerCase();
    final filtered = items
        .where((ex) {
          if (recoveryOnly == true && !ex.isRecoveryMovement) return false;
          if (movementPattern != null &&
              ex.movementPattern != movementPattern) {
            return false;
          }
          if (query.isEmpty) return true;
          return ex.name.toLowerCase().contains(query) ||
              ex.movementPattern.toLowerCase().contains(query) ||
              ex.equipment.any((e) => e.toLowerCase().contains(query));
        })
        .toList(growable: false);
    return Ok(filtered);
  }

  @override
  Future<Result<ExerciseItem>> createClubExercise({
    required String accessToken,
    required String clubId,
    required String name,
    required String movementPattern,
    List<String> equipment = const <String>[],
    List<String> cueBullets = const <String>[],
    String? mediaObjectPath,
    bool isRecoveryMovement = false,
  }) async {
    final created = ExerciseItem(
      id: 'ex-club-${items.length + 1}',
      clubId: clubId,
      name: name,
      movementPattern: movementPattern,
      equipment: equipment,
      cues: ExerciseCues(bullets: cueBullets),
      isRecoveryMovement: isRecoveryMovement,
    );
    items.add(created);
    return Ok(created);
  }

  @override
  Future<Result<ExerciseItem>> updateClubExercise({
    required String accessToken,
    required String clubId,
    required String exerciseId,
    required String name,
    required String movementPattern,
    List<String> equipment = const <String>[],
    List<String> cueBullets = const <String>[],
    String? mediaObjectPath,
    bool isRecoveryMovement = false,
  }) async {
    final idx = items.indexWhere((e) => e.id == exerciseId);
    final updated = ExerciseItem(
      id: exerciseId,
      clubId: clubId,
      name: name,
      movementPattern: movementPattern,
      equipment: equipment,
      cues: ExerciseCues(bullets: cueBullets),
      isRecoveryMovement: isRecoveryMovement,
    );
    items[idx] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<void>> deleteClubExercise({
    required String accessToken,
    required String clubId,
    required String exerciseId,
  }) async {
    items.removeWhere((e) => e.id == exerciseId);
    return const Ok(null);
  }
}

final class _FakeProgramRepo implements ProgramAuthoringRepository {
  final List<ProgramTrackSummary> programs = [];
  final Map<String, List<ProgramWeek>> weeksByProgram = {};
  final Map<String, List<ProgramAssignment>> assignmentsByProgram = {};
  final Map<String, List<WorkoutTemplate>> templatesByWeek = {};
  final Map<String, WorkoutBlock> blocksById = {};
  final Map<String, BlockItem> itemsById = {};

  void seedProgram({
    required ProgramTrackSummary program,
    required ProgramWeek week,
    List<ProgramAssignment> assignments = const [],
    List<WorkoutTemplate> templates = const [],
  }) {
    programs.add(program);
    weeksByProgram[program.id] = [week];
    assignmentsByProgram[program.id] = [...assignments];
    templatesByWeek[week.id] = [...templates];
    for (final t in templates) {
      for (final b in t.blocks) {
        blocksById[b.id] = b;
        for (final i in b.items) {
          itemsById[i.id] = i;
        }
      }
    }
  }

  @override
  Future<Result<List<ProgramTrackSummary>>> listPrograms({
    required String accessToken,
    required String clubId,
    ProgramCategory? category,
    ProgramStatus? status,
  }) async => Ok(
    programs
        .where((p) {
          if (category != null && p.category != category) return false;
          if (status != null && p.status != status) return false;
          return true;
        })
        .toList(growable: false),
  );

  @override
  Future<Result<ProgramTrackSummary>> fetchProgram({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async => Ok(programs.firstWhere((p) => p.id == programId));

  @override
  Future<Result<ProgramTrackSummary>> createProgram({
    required String accessToken,
    required String clubId,
    required String title,
    required ProgramCategory category,
    String description = '',
    bool requiresNonMedicalAck = false,
  }) async {
    final p = ProgramTrackSummary(
      id: 'prog-${programs.length + 1}',
      clubId: clubId,
      title: title,
      category: category,
      description: description,
      requiresNonMedicalAck: requiresNonMedicalAck,
      version: 1,
    );
    programs.add(p);
    weeksByProgram[p.id] = [];
    assignmentsByProgram[p.id] = [];
    return Ok(p);
  }

  @override
  Future<Result<ProgramTrackSummary>> updateProgram({
    required String accessToken,
    required String clubId,
    required String programId,
    required int expectedVersion,
    String? title,
    String? description,
    ProgramCategory? category,
    bool? requiresNonMedicalAck,
    ProgramStatus? status,
  }) async {
    final idx = programs.indexWhere((p) => p.id == programId);
    final current = programs[idx];
    final updated = current.copyWith(
      title: title,
      description: description,
      category: category,
      requiresNonMedicalAck: requiresNonMedicalAck,
      status: status,
      version: current.version + 1,
    );
    programs[idx] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<void>> deleteProgram({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async => const Ok(null);

  @override
  Future<Result<List<ProgramAssignment>>> listAssignments({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async => Ok(assignmentsByProgram[programId] ?? const []);

  @override
  Future<Result<ProgramAssignment>> assignProgramToGroup({
    required String accessToken,
    required String clubId,
    required String programId,
    required String groupId,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
  }) async => const Err(ValidationFailure('Unused', code: 'UNUSED'));

  @override
  Future<Result<void>> removeAssignment({
    required String accessToken,
    required String clubId,
    required String assignmentId,
  }) async => const Ok(null);

  @override
  Future<Result<List<ProgramWeek>>> listWeeks({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async => Ok(weeksByProgram[programId] ?? const []);

  @override
  Future<Result<ProgramWeek>> createWeek({
    required String accessToken,
    required String clubId,
    required String programId,
    required int weekNumber,
    String phaseLabel = 'Accumulation',
    double deloadFactor = 1.0,
  }) async {
    final w = ProgramWeek(
      id: 'wk-$programId-$weekNumber',
      clubId: clubId,
      programId: programId,
      weekNumber: weekNumber,
      phaseLabel: phaseLabel,
      deloadFactor: deloadFactor,
    );
    weeksByProgram.putIfAbsent(programId, () => []).add(w);
    templatesByWeek[w.id] = [];
    return Ok(w);
  }

  @override
  Future<Result<ProgramWeek>> updateWeek({
    required String accessToken,
    required String clubId,
    required String weekId,
    String? phaseLabel,
    double? deloadFactor,
  }) async => const Err(ValidationFailure('Unused', code: 'UNUSED'));

  @override
  Future<Result<List<WorkoutTemplate>>> listWeekTemplates({
    required String accessToken,
    required String clubId,
    required String programWeekId,
    ProgramCategory? programCategory,
  }) async => Ok(templatesByWeek[programWeekId] ?? const []);

  @override
  Future<Result<WorkoutTemplate>> createWorkoutTemplate({
    required String accessToken,
    required String clubId,
    required String programWeekId,
    required int dayOfWeek,
    required String title,
    int estimatedMinutes = 60,
    String coachBrief = '',
    ProgramCategory? programCategory,
  }) async {
    final t = WorkoutTemplate(
      id: 'tpl-$programWeekId-$dayOfWeek',
      clubId: clubId,
      programWeekId: programWeekId,
      dayOfWeek: dayOfWeek,
      title: title,
      category: programCategory,
      estimatedMinutes: estimatedMinutes,
      coachBrief: coachBrief,
    );
    templatesByWeek.putIfAbsent(programWeekId, () => []).add(t);
    return Ok(t);
  }

  @override
  Future<Result<WorkoutTemplate>> updateWorkoutTemplate({
    required String accessToken,
    required String clubId,
    required String templateId,
    required int expectedVersion,
    int? dayOfWeek,
    String? title,
    int? estimatedMinutes,
    String? coachBrief,
    ProgramCategory? programCategory,
  }) async => const Err(ValidationFailure('Unused', code: 'UNUSED'));

  @override
  Future<Result<void>> deleteWorkoutTemplate({
    required String accessToken,
    required String clubId,
    required String templateId,
  }) async => const Ok(null);

  @override
  Future<Result<WorkoutBlock>> upsertWorkoutBlock({
    required String accessToken,
    required String clubId,
    required WorkoutBlock block,
  }) async {
    blocksById[block.id] = block;
    return Ok(block);
  }

  @override
  Future<Result<void>> reorderWorkoutBlocks({
    required String accessToken,
    required String clubId,
    required String workoutTemplateId,
    required List<String> orderedBlockIds,
  }) async => const Ok(null);

  @override
  Future<Result<void>> deleteWorkoutBlock({
    required String accessToken,
    required String clubId,
    required String blockId,
  }) async {
    blocksById.remove(blockId);
    return const Ok(null);
  }

  @override
  Future<Result<BlockItem>> upsertBlockItem({
    required String accessToken,
    required String clubId,
    required BlockItem item,
  }) async {
    itemsById[item.id] = item;
    return Ok(item);
  }

  @override
  Future<Result<void>> reorderBlockItems({
    required String accessToken,
    required String clubId,
    required String workoutBlockId,
    required List<String> orderedItemIds,
  }) async => const Ok(null);

  @override
  Future<Result<void>> deleteBlockItem({
    required String accessToken,
    required String clubId,
    required String itemId,
  }) async {
    itemsById.remove(itemId);
    return const Ok(null);
  }
}

final class _FakeProgramPublishGateway implements ProgramPublishGateway {
  final List<
    ({
      String programId,
      String programWeekId,
      int expectedVersion,
      List<String> groupIds,
      String startsOn,
      String? endsOn,
      bool acknowledgeNonMedical,
    })
  >
  calls = [];

  Result<PublishWeekResult> Function(int expectedVersion)? responder;

  @override
  Future<Result<PublishWeekResult>> publishProgramWeek({
    required String accessToken,
    required String clubId,
    required String programId,
    required String programWeekId,
    required int expectedVersion,
    required List<String> groupIds,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
    bool acknowledgeNonMedical = false,
  }) async {
    calls.add((
      programId: programId,
      programWeekId: programWeekId,
      expectedVersion: expectedVersion,
      groupIds: groupIds,
      startsOn: startsOn,
      endsOn: endsOn,
      acknowledgeNonMedical: acknowledgeNonMedical,
    ));
    if (responder != null) {
      return responder!(expectedVersion);
    }
    return Ok(
      PublishWeekResult(
        programId: programId,
        programWeekId: programWeekId,
        clubId: clubId,
        status: ProgramStatus.published,
        version: expectedVersion + 1,
        requiresNonMedicalAck: acknowledgeNonMedical,
        publishedTemplateCount: 1,
        assignedGroupIds: groupIds,
        publishedAt: DateTime.utc(2026, 12, 26, 19, 0),
      ),
    );
  }
}

Future<
  ({
    _FakeInviteGateway invites,
    _FakeClubRosterRepo roster,
    _FakeExerciseRepo exercises,
    _FakeProgramRepo programs,
    _FakeProgramPublishGateway publish,
  })
>
_configureSignedInCoach({
  required ClubRole role,
  String userId = _coachId,
  Set<String> assignedGroupIds = const <String>{},
  Map<String, GroupRole> groupRoles = const <String, GroupRole>{},
}) async {
  await coachDi.reset();
  final ctx = ClubSessionContext(
    userId: userId,
    clubId: _clubId,
    role: role,
    assignedGroupIds: assignedGroupIds,
    groupRoles: groupRoles,
  );
  final tokens = AuthTokens(
    accessToken: 'jwt-test',
    userId: userId,
    email: 'coach@altis.club',
    expiresAt: DateTime.utc(2026, 12, 31),
  );
  final invites = _FakeInviteGateway();
  final roster = _FakeClubRosterRepo();
  final exercises = _FakeExerciseRepo();
  final programs = _FakeProgramRepo();
  final publish = _FakeProgramPublishGateway();

  configureCoachDependencies(
    envConfig: SupabaseEnvConfig.validated(
      url: 'http://127.0.0.1:54321',
      publishableKey: 'sb_publishable_local_test',
    ),
    authRepository: _FakeAuthRepo(ctx, tokens),
    inviteGateway: invites,
    clubRosterRepository: roster,
    exerciseLibraryRepository: exercises,
    programAuthoringRepository: programs,
    programPublishGateway: publish,
  );
  await coachDi<AuthSessionController>().hydrate(preferredClubId: _clubId);
  return (
    invites: invites,
    roster: roster,
    exercises: exercises,
    programs: programs,
    publish: publish,
  );
}

void main() {
  tearDown(() async {
    await coachDi.reset();
  });

  testWidgets(
    'route navigation & AltisAdaptiveShell render cleanly at desktop and compact widths',
    (tester) async {
      addTearDown(tester.view.reset);
      await _configureSignedInCoach(role: ClubRole.headCoach);

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpWidget(const AltisCoachApp());
      await tester.pumpAndSettle();

      expect(find.text('ALTIS HQ Club'), findsAtLeastNWidgets(1));
      expect(find.byType(NavigationRail), findsOneWidget);

      await tester.tap(find.text('Exercises'));
      await tester.pumpAndSettle();
      expect(find.text('Exercise Library'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Programs'));
      await tester.pumpAndSettle();
      expect(find.text('Programs'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      // Compact viewport switches to bottom NavigationBar without overflow
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Roster switches athlete ScalingTier inline, creates/archives groups, and gates invites by role',
    (tester) async {
      addTearDown(tester.view.reset);
      final deps = await _configureSignedInCoach(role: ClubRole.headCoach);

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpWidget(const AltisCoachApp());
      await tester.pumpAndSettle();

      // Select Competition Squad & switch athlete tier performance -> rx
      await tester.tap(find.text('Competition Squad'));
      await tester.pumpAndSettle();
      expect(find.text(_athleteA), findsOneWidget);

      final rxPillsInRoster = find.text('RX');
      await tester.tap(rxPillsInRoster.last);
      await tester.pumpAndSettle();
      expect(deps.roster.lastUpdatedTier, ScalingTier.rx);

      // Create a Training Group
      await tester.tap(find.text('New Training Group'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Training Group name'),
        'Metabolic Engine',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Discipline tag'),
        'conditioning',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Metabolic Engine'), findsOneWidget);

      // Archive Foundations Strength
      await tester.tap(find.byTooltip('Archive Group').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Archived'), findsOneWidget);

      // Invite dialog hides Club Owner & Head Coach for Head Coach caller
      await tester.tap(find.text('Invite Member'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Email address'),
        'new@altis.club',
      );
      await tester.tap(find.text('Send Invite'));
      await tester.pumpAndSettle();
      expect(deps.invites.sentInvites.single.$1, 'new@altis.club');
      expect(deps.invites.sentInvites.single.$2, ClubRole.athlete);
      expect(find.text('Invite sent to new@altis.club.'), findsOneWidget);

      // Group Coach cannot create/archive groups or invite, but can switch athlete tier
      await _configureSignedInCoach(
        role: ClubRole.groupCoach,
        userId: _groupCoachId,
        assignedGroupIds: const {_groupA},
        groupRoles: const {_groupA: GroupRole.coach},
      );
      await tester.pumpWidget(
        const AltisCoachApp(key: ValueKey('group-coach-roster')),
      );
      await tester.pumpAndSettle();

      expect(find.text('New Training Group'), findsNothing);
      expect(find.text('Invite Member'), findsNothing);
      expect(find.byTooltip('Archive Group'), findsNothing);
      expect(find.textContaining('Group Coach view'), findsOneWidget);
    },
  );

  testWidgets(
    'Exercise Library shows read-only Global Seed badge and full club-owned CRUD',
    (tester) async {
      addTearDown(tester.view.reset);
      await _configureSignedInCoach(role: ClubRole.headCoach);

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpWidget(
        const AltisCoachApp(initialLocation: '/exercises'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Back Squat'), findsOneWidget);
      expect(find.text('Global Seed'), findsOneWidget);
      expect(find.text('Heavy Sled Push'), findsOneWidget);
      expect(find.text('Club Exercise'), findsNWidgets(2));
      // Only club-owned exercises expose edit/delete buttons (2 out of 3)
      expect(find.byTooltip('Edit'), findsNWidgets(2));
      expect(find.byTooltip('Delete'), findsNWidgets(2));

      // Create a new club exercise
      await tester.tap(find.text('New Exercise'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Exercise name'),
        'Trap Bar Deadlift',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Movement pattern'),
        'hinge',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Trap Bar Deadlift'), findsOneWidget);

      // Search filters down to created exercise
      await tester.enterText(find.byType(TextField).first, 'trap bar');
      await tester.pumpAndSettle();
      expect(find.text('Trap Bar Deadlift'), findsOneWidget);
      expect(find.text('Back Squat'), findsNothing);

      // Edit then delete
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Exercise name'),
        'Trap Bar Pull',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Trap Bar Pull'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Trap Bar Pull'), findsNothing);
    },
  );

  testWidgets(
    'Unified 7-day Block Builder supports mixed presets, scaling_variants, live ScalingResolver preview, and NonMedicalBoundaryBanner',
    (tester) async {
      addTearDown(tester.view.reset);
      final deps = await _configureSignedInCoach(role: ClubRole.headCoach);
      deps.programs.seedProgram(
        program: const ProgramTrackSummary(
          id: 'prog-hybrid',
          clubId: _clubId,
          title: 'Hybrid Mesocycle',
          category: ProgramCategory.periodizedHybrid,
          version: 1,
        ),
        week: const ProgramWeek(
          id: 'wk-1',
          clubId: _clubId,
          programId: 'prog-hybrid',
          weekNumber: 1,
          phaseLabel: 'Accumulation',
        ),
      );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1440, 1000);
      await tester.pumpWidget(
        const AltisCoachApp(
          initialLocation: '/programs/prog-hybrid/weeks/wk-1',
        ),
      );
      await tester.pumpAndSettle();

      // Add Monday Workout
      await tester.tap(find.text('Add Workout'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Workout title'),
        'Monday Hybrid',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Monday Hybrid'), findsOneWidget);
      expect(find.byType(NonMedicalBoundaryBanner), findsNothing);

      // Add Strength + Conditioning + Mobility presets in ONE unified builder
      await tester.tap(find.text('Straight Sets'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('EMOM'));
      await tester.pumpAndSettle();
      expect(find.byType(NonMedicalBoundaryBanner), findsNothing);

      // Live preview computes 80 kg for default 100 kg 1RM * 80%
      expect(find.textContaining('80 kg'), findsOneWidget);

      // Adding Mobility Flow triggers NonMedicalBoundaryBanner automatically
      await tester.tap(find.text('Mobility Flow'));
      await tester.pumpAndSettle();
      expect(find.byType(NonMedicalBoundaryBanner), findsAtLeastNWidgets(1));

      // Edit Strength %1RM item to add Foundations cross-type RPE/RIR variant
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      final foundationsSwitch = find.byType(Switch).last;
      await tester.ensureVisible(foundationsSwitch);
      await tester.tap(foundationsSwitch);
      await tester.pumpAndSettle();
      // Pick RPE / RIR override on Foundations card
      final rxOverrideDropdown = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('%1RM'),
      );
      await tester.ensureVisible(rxOverrideDropdown.last);
      await tester.tap(rxOverrideDropdown.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('RPE / RIR').last);
      await tester.pumpAndSettle();
      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      // Last 5 text fields belong to Foundations override: sets, repsMin, repsMax, targetRpe, rest
      final count = dialogFields.evaluate().length;
      await tester.ensureVisible(dialogFields.at(count - 5));
      await tester.enterText(dialogFields.at(count - 5), '3');
      await tester.enterText(dialogFields.at(count - 4), '6');
      await tester.enterText(dialogFields.at(count - 3), '8');
      await tester.enterText(dialogFields.at(count - 2), '7');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Switch preview to Foundations and verify cross-type RPE/RIR scaled summary
      final previewFoundations = find.descendant(
        of: find.byType(TierPreviewPanel),
        matching: find.text('Foundations'),
      );
      await tester.ensureVisible(previewFoundations);
      await tester.tap(previewFoundations);
      await tester.pumpAndSettle();
      expect(find.text('Scaled'), findsOneWidget);
      expect(find.textContaining('3 × 6–8 @ RPE 7'), findsOneWidget);
    },
  );

  testWidgets(
    'Group Coach sees read-only banner on unassigned published program in Week Builder',
    (tester) async {
      addTearDown(tester.view.reset);
      final deps = await _configureSignedInCoach(
        role: ClubRole.groupCoach,
        userId: _groupCoachId,
        assignedGroupIds: const {_groupA},
        groupRoles: const {_groupA: GroupRole.coach},
      );
      deps.programs.seedProgram(
        program: const ProgramTrackSummary(
          id: 'prog-unassigned',
          clubId: _clubId,
          title: 'Mobility Track',
          category: ProgramCategory.mobilityRecovery,
          status: ProgramStatus.published,
          requiresNonMedicalAck: true,
          version: 2,
        ),
        week: const ProgramWeek(
          id: 'wk-u1',
          clubId: _clubId,
          programId: 'prog-unassigned',
          weekNumber: 1,
        ),
        assignments: const [
          ProgramAssignment(
            id: 'pa-b',
            clubId: _clubId,
            programId: 'prog-unassigned',
            groupId: _groupB,
            startsOn: '2026-12-26',
          ),
        ],
      );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpWidget(
        const AltisCoachApp(
          initialLocation: '/programs/prog-unassigned/weeks/wk-u1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NonMedicalBoundaryBanner), findsOneWidget);
      expect(
        find.text('Read-only view: your Club role cannot edit this Program.'),
        findsOneWidget,
      );
      expect(find.text('Add Workout'), findsNothing);
      expect(find.text('Quick Presets'), findsNothing);
      expect(find.text('Publish Week'), findsNothing);
    },
  );

  testWidgets(
    'PublishWeekDialog enforces non-medical ack, assigns 2 groups, and shows success summary',
    (tester) async {
      addTearDown(tester.view.reset);
      final deps = await _configureSignedInCoach(role: ClubRole.headCoach);
      deps.programs.seedProgram(
        program: const ProgramTrackSummary(
          id: 'prog-pub',
          clubId: _clubId,
          title: 'Hybrid Publish Track',
          category: ProgramCategory.periodizedHybrid,
          version: 1,
          requiresNonMedicalAck: false,
        ),
        week: const ProgramWeek(
          id: 'wk-p1',
          clubId: _clubId,
          programId: 'prog-pub',
          weekNumber: 1,
        ),
        templates: [
          WorkoutTemplate(
            id: 'tpl-p1',
            clubId: _clubId,
            programWeekId: 'wk-p1',
            dayOfWeek: 1,
            title: 'Day 1 Flow',
            category: ProgramCategory.periodizedHybrid,
            blocks: [
              ProgramBlockPreset.mobilityFlow(
                clubId: _clubId,
                workoutTemplateId: 'tpl-p1',
                position: 0,
                exerciseId: _exMobility,
              ),
            ],
          ),
        ],
      );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 960);
      await tester.pumpWidget(
        const AltisCoachApp(initialLocation: '/programs/prog-pub/weeks/wk-p1'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Publish Week'));
      await tester.pumpAndSettle();

      expect(find.text('Publish Program Week'), findsOneWidget);
      // Select both groups
      await tester.tap(find.text('Competition Squad'));
      await tester.tap(find.text('Foundations Strength'));
      await tester.pumpAndSettle();

      // Submitting before checking non-medical confirmation stays inside dialog
      final submitInDialog = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Publish Week'),
      );
      await tester.tap(submitInDialog);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(deps.publish.calls, isEmpty);

      // Confirm non-medical boundary and publish
      final ackCheckbox = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('non-medical'),
      );
      await tester.ensureVisible(ackCheckbox.last);
      await tester.tap(ackCheckbox.last);
      await tester.pumpAndSettle();
      await tester.tap(submitInDialog);
      await tester.pumpAndSettle();

      expect(deps.publish.calls, hasLength(1));
      final call = deps.publish.calls.single;
      expect(call.expectedVersion, 1);
      expect(call.acknowledgeNonMedical, isTrue);
      expect(call.groupIds.toSet(), {_groupA, _groupB});
      expect(find.text('Week Published'), findsOneWidget);
      expect(
        find.text('Published 1 Workout Template to 2 Training Groups (v2).'),
        findsOneWidget,
      );
      expect(find.text('v2'), findsOneWidget);
    },
  );

  testWidgets(
    'Publish flow recovers from 409 conflict via Refresh & Retry and surfaces 422/403 banners',
    (tester) async {
      addTearDown(tester.view.reset);
      final deps = await _configureSignedInCoach(role: ClubRole.headCoach);
      deps.programs.seedProgram(
        program: const ProgramTrackSummary(
          id: 'prog-conflict',
          clubId: _clubId,
          title: 'Strength Wave',
          category: ProgramCategory.strengthHypertrophy,
          version: 1,
        ),
        week: const ProgramWeek(
          id: 'wk-c1',
          clubId: _clubId,
          programId: 'prog-conflict',
          weekNumber: 1,
        ),
        templates: const [
          WorkoutTemplate(
            id: 'tpl-c1',
            clubId: _clubId,
            programWeekId: 'wk-c1',
            dayOfWeek: 1,
            title: 'Lower Strength',
            category: ProgramCategory.strengthHypertrophy,
          ),
        ],
      );

      // 1. First call fails 409 while server advances program to v2
      var attempt = 0;
      deps.publish.responder = (expectedVersion) {
        attempt++;
        if (attempt == 1) {
          deps.programs.programs[0] = deps.programs.programs[0].copyWith(
            version: 2,
          );
          return const Err(
            ConflictFailure('Stale version', code: 'VERSION_CONFLICT'),
          );
        }
        return Ok(
          PublishWeekResult(
            programId: 'prog-conflict',
            programWeekId: 'wk-c1',
            clubId: _clubId,
            status: ProgramStatus.published,
            version: expectedVersion + 1,
            requiresNonMedicalAck: false,
            publishedTemplateCount: 1,
            assignedGroupIds: const [_groupA],
            publishedAt: DateTime.utc(2026, 12, 26, 19, 10),
          ),
        );
      };

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 960);
      await tester.pumpWidget(
        const AltisCoachApp(
          initialLocation: '/programs/prog-conflict/weeks/wk-c1',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Publish Week'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Competition Squad'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Publish Week'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Version Conflict'), findsOneWidget);
      expect(find.text('Refresh & Retry'), findsOneWidget);

      await tester.tap(find.text('Refresh & Retry'));
      await tester.pumpAndSettle();
      expect(deps.publish.calls.last.expectedVersion, 2);
      expect(find.text('Week Published'), findsOneWidget);
      expect(find.text('v3'), findsOneWidget);

      // 2. 422 Validation Error banner
      deps.publish.responder = (_) => const Err(
        ValidationFailure(
          'At least one valid block is required.',
          code: 'VALIDATION_ERROR',
        ),
      );
      await tester.tap(find.text('Publish Week'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Publish Week'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cannot Publish Week'), findsOneWidget);
      expect(
        find.text('At least one valid block is required.'),
        findsOneWidget,
      );

      // 3. 403 Permission Error banner
      deps.publish.responder = (_) =>
          const Err(AuthorizationFailure('Forbidden', code: 'FORBIDDEN'));
      await tester.tap(find.text('Publish Week'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Publish Week'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Permission Required'), findsOneWidget);
    },
  );

  testWidgets(
    'Unauthenticated Coach Studio sign-in dialog validates errors, loads roster, signs out, and fits compact viewport',
    (tester) async {
      addTearDown(tester.view.reset);
      await coachDi.reset();
      const ctx = ClubSessionContext(
        userId: _coachId,
        clubId: _clubId,
        role: ClubRole.headCoach,
        assignedGroupIds: <String>{},
      );
      configureCoachDependencies(
        envConfig: SupabaseEnvConfig.validated(
          url: 'http://127.0.0.1:54321',
          publishableKey: 'sb_publishable_local_test',
        ),
        authRepository: _FakeAuthRepo(ctx, null),
        inviteGateway: _FakeInviteGateway(),
        clubRosterRepository: _FakeClubRosterRepo(),
        exerciseLibraryRepository: _FakeExerciseRepo(),
        programAuthoringRepository: _FakeProgramRepo(),
        programPublishGateway: _FakeProgramPublishGateway(),
      );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpWidget(const AltisCoachApp());
      await tester.pumpAndSettle();

      // Banner Sign In CTA is visible while unauthenticated
      expect(find.text('Sign In'), findsOneWidget);

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Sign In to ALTIS'), findsOneWidget);

      // Invalid password shows inline error inside dialog
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), 'coach@altis.club');
      await tester.enterText(fields.at(1), 'wrong');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Sign In'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Invalid login credentials'), findsOneWidget);

      // Valid password closes dialog and loads club roster
      await tester.enterText(fields.at(1), 'ValidPass123!');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Sign In'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('ALTIS HQ Club'), findsAtLeastNWidgets(1));
      expect(find.text('Competition Squad'), findsOneWidget);
      expect(find.byTooltip('Sign Out'), findsOneWidget);

      // Sign Out returns banner and clears authenticated club subtitle
      await tester.tap(find.byTooltip('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsOneWidget);

      // Compact viewport while unauthenticated has zero overflow
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
