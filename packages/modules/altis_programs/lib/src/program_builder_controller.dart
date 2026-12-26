import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:meta/meta.dart';

import 'program_models.dart';
import 'program_permission_policy.dart';
import 'program_publish_gateway.dart';
import 'program_repository.dart';

/// Immutable state snapshot for [ProgramBuilderController].
@immutable
final class ProgramBuilderState {
  const ProgramBuilderState({
    this.programs = const <ProgramTrackSummary>[],
    this.activeProgram,
    this.weeks = const <ProgramWeek>[],
    this.activeWeek,
    this.isLoading = false,
    this.lastError,
  });

  final List<ProgramTrackSummary> programs;
  final ProgramTrackSummary? activeProgram;
  final List<ProgramWeek> weeks;
  final ProgramWeekAggregate? activeWeek;
  final bool isLoading;
  final AltisFailure? lastError;

  ProgramBuilderState copyWith({
    List<ProgramTrackSummary>? programs,
    ProgramTrackSummary? activeProgram,
    List<ProgramWeek>? weeks,
    ProgramWeekAggregate? activeWeek,
    bool clearActiveWeek = false,
    bool? isLoading,
    AltisFailure? lastError,
    bool clearError = false,
  }) => ProgramBuilderState(
    programs: programs ?? this.programs,
    activeProgram: activeProgram ?? this.activeProgram,
    weeks: weeks ?? this.weeks,
    activeWeek: clearActiveWeek ? null : (activeWeek ?? this.activeWeek),
    isLoading: isLoading ?? this.isLoading,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );
}

/// Pure-Dart polymorphic program, week & block authoring controller powering
/// Coach Studio (`altis_coach`).
final class ProgramBuilderController {
  ProgramBuilderController({
    required this.repository,
    required ClubSessionContext? Function() sessionContextProvider,
    required String? Function() accessTokenProvider,
    ProgramPublishGateway? publishGateway,
  }) : _sessionContextProvider = sessionContextProvider,
       _accessTokenProvider = accessTokenProvider,
       _publishGateway = publishGateway;

  final ProgramAuthoringRepository repository;
  final ClubSessionContext? Function() _sessionContextProvider;
  final String? Function() _accessTokenProvider;
  final ProgramPublishGateway? _publishGateway;

  final StreamController<ProgramBuilderState> _controller =
      StreamController<ProgramBuilderState>.broadcast();

  ProgramBuilderState _currentState = const ProgramBuilderState();

  ProgramBuilderState get currentState => _currentState;
  Stream<ProgramBuilderState> get states => _controller.stream;

  Future<Result<List<ProgramTrackSummary>>> loadPrograms({
    ProgramCategory? category,
    ProgramStatus? status,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<List<ProgramTrackSummary>>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    _emit(_currentState.copyWith(isLoading: true, clearError: true));
    final res = await repository.listPrograms(
      accessToken: token,
      clubId: ctx.clubId,
      category: category,
      status: status,
    );
    if (res case Err<List<ProgramTrackSummary>>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<List<ProgramTrackSummary>>(failure);
    }

    final programs = (res as Ok<List<ProgramTrackSummary>>).value;
    _emit(
      _currentState.copyWith(
        programs: List<ProgramTrackSummary>.unmodifiable(programs),
        isLoading: false,
        clearError: true,
      ),
    );
    return Ok<List<ProgramTrackSummary>>(programs);
  }

  Future<Result<ProgramBuilderState>> openProgram(
    String programId, {
    int? weekNumber,
    String? weekId,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ProgramBuilderState>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    _emit(_currentState.copyWith(isLoading: true, clearError: true));

    final programRes = await repository.fetchProgram(
      accessToken: token,
      clubId: ctx.clubId,
      programId: programId,
    );
    if (programRes case Err<ProgramTrackSummary>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ProgramBuilderState>(failure);
    }
    final program = (programRes as Ok<ProgramTrackSummary>).value;

    final assignmentsRes = await repository.listAssignments(
      accessToken: token,
      clubId: ctx.clubId,
      programId: programId,
    );
    if (assignmentsRes case Err<List<ProgramAssignment>>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ProgramBuilderState>(failure);
    }
    final assignments = (assignmentsRes as Ok<List<ProgramAssignment>>).value;
    final assignedGroupIds = assignments.map((a) => a.groupId).toSet();

    if (!ProgramPermissionPolicy.canReadProgram(
      ctx,
      program,
      assignedGroupIds: assignedGroupIds,
    )) {
      const failure = AuthorizationFailure(
        'Not authorized to view this program.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return const Err<ProgramBuilderState>(failure);
    }

    final weeksRes = await repository.listWeeks(
      accessToken: token,
      clubId: ctx.clubId,
      programId: programId,
    );
    if (weeksRes case Err<List<ProgramWeek>>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ProgramBuilderState>(failure);
    }
    final weeks = (weeksRes as Ok<List<ProgramWeek>>).value;

    ProgramWeekAggregate? aggregate;
    if (weeks.isNotEmpty) {
      ProgramWeek selectedWeek;
      if (weekId != null) {
        selectedWeek = weeks.firstWhere(
          (w) => w.id == weekId,
          orElse: () => weekNumber == null
              ? weeks.first
              : weeks.firstWhere(
                  (w) => w.weekNumber == weekNumber,
                  orElse: () => weeks.first,
                ),
        );
      } else if (weekNumber != null) {
        selectedWeek = weeks.firstWhere(
          (w) => w.weekNumber == weekNumber,
          orElse: () => weeks.first,
        );
      } else {
        selectedWeek = weeks.first;
      }
      final templatesRes = await repository.listWeekTemplates(
        accessToken: token,
        clubId: ctx.clubId,
        programWeekId: selectedWeek.id,
        programCategory: program.category,
      );
      if (templatesRes case Err<List<WorkoutTemplate>>(:final failure)) {
        _emit(_currentState.copyWith(isLoading: false, lastError: failure));
        return Err<ProgramBuilderState>(failure);
      }
      final templates = (templatesRes as Ok<List<WorkoutTemplate>>).value;
      aggregate = ProgramWeekAggregate(
        program: program,
        week: selectedWeek,
        assignments: assignments,
        templates: templates,
      );
    }

    final nextState = _currentState.copyWith(
      activeProgram: program,
      weeks: List<ProgramWeek>.unmodifiable(weeks),
      activeWeek: aggregate,
      clearActiveWeek: aggregate == null,
      isLoading: false,
      clearError: true,
    );
    _emit(nextState);
    return Ok<ProgramBuilderState>(nextState);
  }

  Future<Result<ProgramTrackSummary>> createProgram({
    required String title,
    required ProgramCategory category,
    String description = '',
    bool requiresNonMedicalAck = false,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramTrackSummary>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ProgramPermissionPolicy.canManagePrograms(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may create programs.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ProgramTrackSummary>(failure);
    }

    final res = await repository.createProgram(
      accessToken: token,
      clubId: ctx.clubId,
      title: title,
      category: category,
      description: description,
      requiresNonMedicalAck:
          requiresNonMedicalAck || category.requiresNonMedicalBoundary,
    );
    if (res case Err<ProgramTrackSummary>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramTrackSummary>(failure);
    }

    final created = (res as Ok<ProgramTrackSummary>).value;
    _emit(
      _currentState.copyWith(
        programs: List<ProgramTrackSummary>.unmodifiable(<ProgramTrackSummary>[
          created,
          ..._currentState.programs,
        ]),
        activeProgram: created,
        weeks: const <ProgramWeek>[],
        clearActiveWeek: true,
        clearError: true,
      ),
    );
    return Ok<ProgramTrackSummary>(created);
  }

  Future<Result<ProgramTrackSummary>> updateActiveProgram({
    String? title,
    String? description,
    ProgramCategory? category,
    bool? requiresNonMedicalAck,
    ProgramStatus? status,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramTrackSummary>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ProgramPermissionPolicy.canManagePrograms(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may update program headers.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ProgramTrackSummary>(failure);
    }

    final active = _currentState.activeProgram;
    if (active == null) {
      const failure = ValidationFailure(
        'Open or create a program before updating.',
        code: 'NO_ACTIVE_PROGRAM',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ProgramTrackSummary>(failure);
    }

    final res = await repository.updateProgram(
      accessToken: token,
      clubId: ctx.clubId,
      programId: active.id,
      expectedVersion: active.version,
      title: title,
      description: description,
      category: category,
      requiresNonMedicalAck: requiresNonMedicalAck,
      status: status,
    );
    if (res case Err<ProgramTrackSummary>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramTrackSummary>(failure);
    }

    final updated = (res as Ok<ProgramTrackSummary>).value;
    _replaceActiveProgram(updated);
    return Ok<ProgramTrackSummary>(updated);
  }

  Future<Result<ProgramAssignment>> assignActiveProgramToGroup({
    required String groupId,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramAssignment>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ProgramPermissionPolicy.canManagePrograms(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may assign programs to groups.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ProgramAssignment>(failure);
    }

    final active = _currentState.activeProgram;
    if (active == null) {
      const failure = ValidationFailure(
        'Open or create a program before assigning groups.',
        code: 'NO_ACTIVE_PROGRAM',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ProgramAssignment>(failure);
    }

    final res = await repository.assignProgramToGroup(
      accessToken: token,
      clubId: ctx.clubId,
      programId: active.id,
      groupId: groupId,
      startsOn: startsOn,
      endsOn: endsOn,
      activeWeekOffset: activeWeekOffset,
    );
    if (res case Err<ProgramAssignment>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramAssignment>(failure);
    }

    final assignment = (res as Ok<ProgramAssignment>).value;
    final week = _currentState.activeWeek;
    if (week != null) {
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(
            assignments: <ProgramAssignment>[...week.assignments, assignment],
          ),
          clearError: true,
        ),
      );
    } else {
      _emit(_currentState.copyWith(clearError: true));
    }
    return Ok<ProgramAssignment>(assignment);
  }

  Future<Result<void>> removeProgramAssignment(String assignmentId) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ProgramPermissionPolicy.canManagePrograms(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may remove program assignments.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<void>(failure);
    }

    final res = await repository.removeAssignment(
      accessToken: token,
      clubId: ctx.clubId,
      assignmentId: assignmentId,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final week = _currentState.activeWeek;
    if (week != null) {
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(
            assignments: week.assignments
                .where((a) => a.id != assignmentId)
                .toList(growable: false),
          ),
          clearError: true,
        ),
      );
    } else {
      _emit(_currentState.copyWith(clearError: true));
    }
    return const Ok<void>(null);
  }

  Future<Result<ProgramWeek>> addWeek({
    required int weekNumber,
    String phaseLabel = 'Accumulation',
    double deloadFactor = 1.0,
  }) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramWeek>(failure);
    }
    final (ctx, token, program) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.createWeek(
      accessToken: token,
      clubId: ctx.clubId,
      programId: program.id,
      weekNumber: weekNumber,
      phaseLabel: phaseLabel,
      deloadFactor: deloadFactor,
    );
    if (res case Err<ProgramWeek>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ProgramWeek>(failure);
    }

    final week = (res as Ok<ProgramWeek>).value;
    final nextWeeks = <ProgramWeek>[..._currentState.weeks, week]
      ..sort((a, b) => a.weekNumber.compareTo(b.weekNumber));
    final currentAssignments =
        _currentState.activeWeek?.assignments ?? const <ProgramAssignment>[];
    _emit(
      _currentState.copyWith(
        weeks: List<ProgramWeek>.unmodifiable(nextWeeks),
        activeWeek: ProgramWeekAggregate(
          program: program,
          week: week,
          assignments: currentAssignments,
          templates: const <WorkoutTemplate>[],
        ),
        clearError: true,
      ),
    );
    return Ok<ProgramWeek>(week);
  }

  Future<Result<WorkoutTemplate>> createDayTemplate({
    required int dayOfWeek,
    required String title,
    int estimatedMinutes = 60,
    String coachBrief = '',
  }) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<WorkoutTemplate>(failure);
    }
    final (ctx, token, program) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;
    final week = _currentState.activeWeek;
    if (week == null) {
      const failure = ValidationFailure(
        'Select or add a program week before creating workouts.',
        code: 'NO_ACTIVE_WEEK',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<WorkoutTemplate>(failure);
    }

    final res = await repository.createWorkoutTemplate(
      accessToken: token,
      clubId: ctx.clubId,
      programWeekId: week.week.id,
      dayOfWeek: dayOfWeek,
      title: title,
      estimatedMinutes: estimatedMinutes,
      coachBrief: coachBrief,
      programCategory: program.category,
    );
    if (res case Err<WorkoutTemplate>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<WorkoutTemplate>(failure);
    }

    final created = (res as Ok<WorkoutTemplate>).value;
    final nextTemplates = <WorkoutTemplate>[...week.templates, created]
      ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
    _emit(
      _currentState.copyWith(
        activeWeek: week.copyWith(templates: nextTemplates),
        clearError: true,
      ),
    );
    return Ok<WorkoutTemplate>(created);
  }

  Future<Result<WorkoutTemplate>> updateDayTemplate({
    required WorkoutTemplate template,
    int? dayOfWeek,
    String? title,
    int? estimatedMinutes,
    String? coachBrief,
  }) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<WorkoutTemplate>(failure);
    }
    final (ctx, token, program) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.updateWorkoutTemplate(
      accessToken: token,
      clubId: ctx.clubId,
      templateId: template.id,
      expectedVersion: template.version,
      dayOfWeek: dayOfWeek,
      title: title,
      estimatedMinutes: estimatedMinutes,
      coachBrief: coachBrief,
      programCategory: program.category,
    );
    if (res case Err<WorkoutTemplate>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<WorkoutTemplate>(failure);
    }

    final updated = (res as Ok<WorkoutTemplate>).value;
    final week = _currentState.activeWeek;
    if (week != null) {
      final merged = WorkoutTemplate(
        id: updated.id,
        clubId: updated.clubId,
        programWeekId: updated.programWeekId,
        dayOfWeek: updated.dayOfWeek,
        title: updated.title,
        category: updated.category ?? template.category,
        estimatedMinutes: updated.estimatedMinutes,
        coachBrief: updated.coachBrief,
        version: updated.version,
        blocks: updated.blocks.isNotEmpty ? updated.blocks : template.blocks,
      );
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(
            templates: week.templates
                .map((t) => t.id == merged.id ? merged : t)
                .toList(growable: false),
          ),
          clearError: true,
        ),
      );
    }
    return Ok<WorkoutTemplate>(updated);
  }

  Future<Result<void>> deleteDayTemplate(String templateId) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token, _) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.deleteWorkoutTemplate(
      accessToken: token,
      clubId: ctx.clubId,
      templateId: templateId,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final week = _currentState.activeWeek;
    if (week != null) {
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(
            templates: week.templates
                .where((t) => t.id != templateId)
                .toList(growable: false),
          ),
          clearError: true,
        ),
      );
    }
    return const Ok<void>(null);
  }

  Future<Result<WorkoutBlock>> saveBlock(WorkoutBlock block) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<WorkoutBlock>(failure);
    }
    final (ctx, token, program) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.upsertWorkoutBlock(
      accessToken: token,
      clubId: ctx.clubId,
      block: block,
    );
    if (res case Err<WorkoutBlock>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<WorkoutBlock>(failure);
    }
    final saved = (res as Ok<WorkoutBlock>).value;

    // Persist child items if caller passed a hydrated block (e.g., from ProgramBlockPreset).
    final savedItems = <BlockItem>[];
    for (final item in block.items) {
      final itemRes = await repository.upsertBlockItem(
        accessToken: token,
        clubId: ctx.clubId,
        item: item,
      );
      if (itemRes case Err<BlockItem>(:final failure)) {
        _emit(_currentState.copyWith(lastError: failure));
        return Err<WorkoutBlock>(failure);
      }
      savedItems.add((itemRes as Ok<BlockItem>).value);
    }

    final hydratedBlock = WorkoutBlock(
      id: saved.id,
      clubId: saved.clubId,
      workoutTemplateId: saved.workoutTemplateId,
      position: saved.position,
      blockType: saved.blockType,
      title: saved.title,
      timerConfig: saved.timerConfig,
      scalingOverrides: saved.scalingOverrides,
      notes: saved.notes,
      items: savedItems.isNotEmpty ? savedItems : saved.items,
    );

    _putBlockInState(hydratedBlock);

    final triggersNonMedical =
        hydratedBlock.blockType == BlockType.mobilityFlow ||
        hydratedBlock.items.any(
          (i) =>
              i.prescriptionType == PrescriptionType.holdBreath ||
              i.scalingVariants.values.any(
                (v) => v.prescriptionType == PrescriptionType.holdBreath,
              ),
        );
    if (triggersNonMedical) {
      await _maybeUpgradeNonMedicalAck(ctx, token, program);
    }

    return Ok<WorkoutBlock>(hydratedBlock);
  }

  Future<Result<void>> reorderBlocks({
    required String workoutTemplateId,
    required List<String> orderedBlockIds,
  }) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token, _) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.reorderWorkoutBlocks(
      accessToken: token,
      clubId: ctx.clubId,
      workoutTemplateId: workoutTemplateId,
      orderedBlockIds: orderedBlockIds,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final week = _currentState.activeWeek;
    if (week != null) {
      final positionById = <String, int>{
        for (var i = 0; i < orderedBlockIds.length; i++) orderedBlockIds[i]: i,
      };
      final nextTemplates = week.templates
          .map((t) {
            if (t.id != workoutTemplateId) return t;
            final reordered =
                t.blocks
                    .map(
                      (b) => WorkoutBlock(
                        id: b.id,
                        clubId: b.clubId,
                        workoutTemplateId: b.workoutTemplateId,
                        position: positionById[b.id] ?? b.position,
                        blockType: b.blockType,
                        title: b.title,
                        timerConfig: b.timerConfig,
                        scalingOverrides: b.scalingOverrides,
                        notes: b.notes,
                        items: b.items,
                      ),
                    )
                    .toList()
                  ..sort((a, b) => a.position.compareTo(b.position));
            return WorkoutTemplate(
              id: t.id,
              clubId: t.clubId,
              programWeekId: t.programWeekId,
              dayOfWeek: t.dayOfWeek,
              title: t.title,
              category: t.category,
              estimatedMinutes: t.estimatedMinutes,
              coachBrief: t.coachBrief,
              version: t.version,
              blocks: reordered,
            );
          })
          .toList(growable: false);
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(templates: nextTemplates),
          clearError: true,
        ),
      );
    }
    return const Ok<void>(null);
  }

  Future<Result<void>> deleteBlock(String blockId) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token, _) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.deleteWorkoutBlock(
      accessToken: token,
      clubId: ctx.clubId,
      blockId: blockId,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final week = _currentState.activeWeek;
    if (week != null) {
      final nextTemplates = week.templates
          .map(
            (t) => WorkoutTemplate(
              id: t.id,
              clubId: t.clubId,
              programWeekId: t.programWeekId,
              dayOfWeek: t.dayOfWeek,
              title: t.title,
              category: t.category,
              estimatedMinutes: t.estimatedMinutes,
              coachBrief: t.coachBrief,
              version: t.version,
              blocks: t.blocks
                  .where((b) => b.id != blockId)
                  .toList(growable: false),
            ),
          )
          .toList(growable: false);
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(templates: nextTemplates),
          clearError: true,
        ),
      );
    }
    return const Ok<void>(null);
  }

  Future<Result<BlockItem>> saveBlockItem(BlockItem item) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<BlockItem>(failure);
    }
    final (ctx, token, program) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.upsertBlockItem(
      accessToken: token,
      clubId: ctx.clubId,
      item: item,
    );
    if (res case Err<BlockItem>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<BlockItem>(failure);
    }

    final saved = (res as Ok<BlockItem>).value;
    _putItemInState(saved);

    if (saved.prescriptionType == PrescriptionType.holdBreath ||
        saved.scalingVariants.values.any(
          (v) => v.prescriptionType == PrescriptionType.holdBreath,
        )) {
      await _maybeUpgradeNonMedicalAck(ctx, token, program);
    }
    return Ok<BlockItem>(saved);
  }

  Future<Result<void>> reorderBlockItems({
    required String workoutBlockId,
    required List<String> orderedItemIds,
  }) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token, _) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.reorderBlockItems(
      accessToken: token,
      clubId: ctx.clubId,
      workoutBlockId: workoutBlockId,
      orderedItemIds: orderedItemIds,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final week = _currentState.activeWeek;
    if (week != null) {
      final posById = <String, int>{
        for (var i = 0; i < orderedItemIds.length; i++) orderedItemIds[i]: i,
      };
      final nextTemplates = week.templates
          .map(
            (t) => WorkoutTemplate(
              id: t.id,
              clubId: t.clubId,
              programWeekId: t.programWeekId,
              dayOfWeek: t.dayOfWeek,
              title: t.title,
              category: t.category,
              estimatedMinutes: t.estimatedMinutes,
              coachBrief: t.coachBrief,
              version: t.version,
              blocks: t.blocks
                  .map((b) {
                    if (b.id != workoutBlockId) return b;
                    final reordered =
                        b.items
                            .map(
                              (i) => BlockItem(
                                id: i.id,
                                clubId: i.clubId,
                                workoutBlockId: i.workoutBlockId,
                                exerciseId: i.exerciseId,
                                position: posById[i.id] ?? i.position,
                                prescription: i.prescription,
                                scalingVariants: i.scalingVariants,
                                restSeconds: i.restSeconds,
                                tempo: i.tempo,
                              ),
                            )
                            .toList()
                          ..sort((a, b) => a.position.compareTo(b.position));
                    return WorkoutBlock(
                      id: b.id,
                      clubId: b.clubId,
                      workoutTemplateId: b.workoutTemplateId,
                      position: b.position,
                      blockType: b.blockType,
                      title: b.title,
                      timerConfig: b.timerConfig,
                      scalingOverrides: b.scalingOverrides,
                      notes: b.notes,
                      items: reordered,
                    );
                  })
                  .toList(growable: false),
            ),
          )
          .toList(growable: false);
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(templates: nextTemplates),
          clearError: true,
        ),
      );
    }
    return const Ok<void>(null);
  }

  Future<Result<void>> deleteBlockItem(String itemId) async {
    final gate = _requireContentEditor();
    if (gate case Err<(ClubSessionContext, String, ProgramTrackSummary)>(
      :final failure,
    )) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token, _) =
        (gate as Ok<(ClubSessionContext, String, ProgramTrackSummary)>).value;

    final res = await repository.deleteBlockItem(
      accessToken: token,
      clubId: ctx.clubId,
      itemId: itemId,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final week = _currentState.activeWeek;
    if (week != null) {
      final nextTemplates = week.templates
          .map(
            (t) => WorkoutTemplate(
              id: t.id,
              clubId: t.clubId,
              programWeekId: t.programWeekId,
              dayOfWeek: t.dayOfWeek,
              title: t.title,
              category: t.category,
              estimatedMinutes: t.estimatedMinutes,
              coachBrief: t.coachBrief,
              version: t.version,
              blocks: t.blocks
                  .map(
                    (b) => WorkoutBlock(
                      id: b.id,
                      clubId: b.clubId,
                      workoutTemplateId: b.workoutTemplateId,
                      position: b.position,
                      blockType: b.blockType,
                      title: b.title,
                      timerConfig: b.timerConfig,
                      scalingOverrides: b.scalingOverrides,
                      notes: b.notes,
                      items: b.items
                          .where((i) => i.id != itemId)
                          .toList(growable: false),
                    ),
                  )
                  .toList(growable: false),
            ),
          )
          .toList(growable: false);
      _emit(
        _currentState.copyWith(
          activeWeek: week.copyWith(templates: nextTemplates),
          clearError: true,
        ),
      );
    }
    return const Ok<void>(null);
  }

  /// Resolves a daily workout template for live tier preview inside Coach Studio.
  Result<ResolvedWorkoutTemplate> previewActiveDay({
    required String templateId,
    required ScalingTier tier,
    required WeightUnit unit,
    Map<String, double> oneRepMaxByExerciseId = const <String, double>{},
    double? roundingIncrement,
  }) {
    final week = _currentState.activeWeek;
    if (week == null) {
      return const Err<ResolvedWorkoutTemplate>(
        ValidationFailure(
          'No active program week loaded for preview.',
          code: 'NO_ACTIVE_WEEK',
        ),
      );
    }
    WorkoutTemplate? target;
    for (final template in week.templates) {
      if (template.id == templateId) {
        target = template;
        break;
      }
    }
    if (target == null) {
      return const Err<ResolvedWorkoutTemplate>(
        ValidationFailure(
          'Workout template not found in active week.',
          code: 'NOT_FOUND',
        ),
      );
    }
    return Ok<ResolvedWorkoutTemplate>(
      week.previewTemplate(
        template: target,
        tier: tier,
        unit: unit,
        oneRepMaxByExerciseId: oneRepMaxByExerciseId,
        roundingIncrement: roundingIncrement,
      ),
    );
  }

  /// Atomically publishes the active Program Week to the selected Training Groups
  /// via [ProgramPublishGateway], preserving optimistic concurrency (`version`).
  Future<Result<PublishWeekResult>> publishActiveWeek({
    required List<String> groupIds,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
    bool acknowledgeNonMedical = false,
  }) async {
    final gateway = _publishGateway;
    if (gateway == null) {
      const failure = ValidationFailure(
        'Publish gateway is not configured.',
        code: 'PUBLISH_GATEWAY_NOT_CONFIGURED',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<PublishWeekResult>(failure);
    }

    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<PublishWeekResult>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ProgramPermissionPolicy.canManagePrograms(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may publish program weeks.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<PublishWeekResult>(failure);
    }

    final week = _currentState.activeWeek;
    if (week == null) {
      const failure = ValidationFailure(
        'Open a program week before publishing.',
        code: 'NO_ACTIVE_WEEK',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<PublishWeekResult>(failure);
    }

    _emit(_currentState.copyWith(isLoading: true, clearError: true));

    final result = await gateway.publishProgramWeek(
      accessToken: token,
      clubId: ctx.clubId,
      programId: week.program.id,
      programWeekId: week.week.id,
      expectedVersion: week.program.version,
      groupIds: groupIds,
      startsOn: startsOn,
      endsOn: endsOn,
      activeWeekOffset: activeWeekOffset,
      acknowledgeNonMedical: acknowledgeNonMedical,
    );

    if (result case Err<PublishWeekResult>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<PublishWeekResult>(failure);
    }

    final published = (result as Ok<PublishWeekResult>).value;
    final updatedProgram = week.program.copyWith(
      status: published.status,
      version: published.version,
      requiresNonMedicalAck: published.requiresNonMedicalAck,
      updatedAt: published.publishedAt,
    );

    final assignedSet = published.assignedGroupIds.toSet();
    final existingByGroup = <String, ProgramAssignment>{
      for (final a in week.assignments) a.groupId: a,
    };
    final nextAssignments = <ProgramAssignment>[
      for (final a in week.assignments)
        if (!assignedSet.contains(a.groupId)) a,
      for (final groupId in published.assignedGroupIds)
        ProgramAssignment(
          id: existingByGroup[groupId]?.id ?? UuidV7.generate(),
          clubId: ctx.clubId,
          programId: updatedProgram.id,
          groupId: groupId,
          startsOn: startsOn,
          endsOn: endsOn,
          activeWeekOffset: activeWeekOffset,
          updatedAt: published.publishedAt,
        ),
    ];

    final nextPrograms = _currentState.programs
        .map((p) => p.id == updatedProgram.id ? updatedProgram : p)
        .toList(growable: false);

    _emit(
      _currentState.copyWith(
        programs: List<ProgramTrackSummary>.unmodifiable(nextPrograms),
        activeProgram: updatedProgram,
        activeWeek: week.copyWith(
          program: updatedProgram,
          assignments: nextAssignments,
        ),
        isLoading: false,
        clearError: true,
      ),
    );
    return Ok<PublishWeekResult>(published);
  }

  Future<void> dispose() => _controller.close();

  /// Upgrades `programs.requires_non_medical_ack = true` ONLY when the active
  /// caller is permitted to update `public.programs` (never fires a forbidden
  /// PATCH for `group_coach`, whose RLS scope is content-only).
  Future<void> _maybeUpgradeNonMedicalAck(
    ClubSessionContext ctx,
    String token,
    ProgramTrackSummary program,
  ) async {
    if (program.requiresNonMedicalAck) return;
    if (!ProgramPermissionPolicy.canManagePrograms(ctx)) return;
    final current = _currentState.activeProgram ?? program;
    if (current.requiresNonMedicalAck) return;

    final upgradeRes = await repository.updateProgram(
      accessToken: token,
      clubId: ctx.clubId,
      programId: current.id,
      expectedVersion: current.version,
      requiresNonMedicalAck: true,
    );
    if (upgradeRes case Ok<ProgramTrackSummary>(:final value)) {
      _replaceActiveProgram(value);
    }
  }

  void _replaceActiveProgram(ProgramTrackSummary updated) {
    final nextPrograms = _currentState.programs
        .map((p) => p.id == updated.id ? updated : p)
        .toList(growable: false);
    final week = _currentState.activeWeek;
    _emit(
      _currentState.copyWith(
        programs: List<ProgramTrackSummary>.unmodifiable(nextPrograms),
        activeProgram: updated,
        activeWeek: week?.copyWith(program: updated),
        clearError: true,
      ),
    );
  }

  void _putBlockInState(WorkoutBlock block) {
    final week = _currentState.activeWeek;
    if (week == null) return;
    final nextTemplates = week.templates
        .map((t) {
          if (t.id != block.workoutTemplateId) return t;
          final blocks = <WorkoutBlock>[];
          var replaced = false;
          for (final existing in t.blocks) {
            if (existing.id == block.id) {
              blocks.add(block);
              replaced = true;
            } else {
              blocks.add(existing);
            }
          }
          if (!replaced) blocks.add(block);
          blocks.sort((a, b) => a.position.compareTo(b.position));
          return WorkoutTemplate(
            id: t.id,
            clubId: t.clubId,
            programWeekId: t.programWeekId,
            dayOfWeek: t.dayOfWeek,
            title: t.title,
            category: t.category,
            estimatedMinutes: t.estimatedMinutes,
            coachBrief: t.coachBrief,
            version: t.version,
            blocks: blocks,
          );
        })
        .toList(growable: false);
    _emit(
      _currentState.copyWith(
        activeWeek: week.copyWith(templates: nextTemplates),
        clearError: true,
      ),
    );
  }

  void _putItemInState(BlockItem item) {
    final week = _currentState.activeWeek;
    if (week == null) return;
    final nextTemplates = week.templates
        .map(
          (t) => WorkoutTemplate(
            id: t.id,
            clubId: t.clubId,
            programWeekId: t.programWeekId,
            dayOfWeek: t.dayOfWeek,
            title: t.title,
            category: t.category,
            estimatedMinutes: t.estimatedMinutes,
            coachBrief: t.coachBrief,
            version: t.version,
            blocks: t.blocks
                .map((b) {
                  if (b.id != item.workoutBlockId) return b;
                  final items = <BlockItem>[];
                  var replaced = false;
                  for (final existing in b.items) {
                    if (existing.id == item.id) {
                      items.add(item);
                      replaced = true;
                    } else {
                      items.add(existing);
                    }
                  }
                  if (!replaced) items.add(item);
                  items.sort((a, b) => a.position.compareTo(b.position));
                  return WorkoutBlock(
                    id: b.id,
                    clubId: b.clubId,
                    workoutTemplateId: b.workoutTemplateId,
                    position: b.position,
                    blockType: b.blockType,
                    title: b.title,
                    timerConfig: b.timerConfig,
                    scalingOverrides: b.scalingOverrides,
                    notes: b.notes,
                    items: items,
                  );
                })
                .toList(growable: false),
          ),
        )
        .toList(growable: false);
    _emit(
      _currentState.copyWith(
        activeWeek: week.copyWith(templates: nextTemplates),
        clearError: true,
      ),
    );
  }

  Result<(ClubSessionContext, String)> _requireSession() {
    final ctx = _sessionContextProvider();
    final token = _accessTokenProvider();
    if (ctx == null || token == null || token.trim().isEmpty) {
      return const Err<(ClubSessionContext, String)>(
        AuthorizationFailure(
          'Sign in with an active club session first.',
          code: 'UNAUTHENTICATED',
        ),
      );
    }
    return Ok<(ClubSessionContext, String)>((ctx, token));
  }

  Result<(ClubSessionContext, String, ProgramTrackSummary)>
  _requireContentEditor() {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      return Err<(ClubSessionContext, String, ProgramTrackSummary)>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;
    final active = _currentState.activeProgram;
    if (active == null) {
      return const Err<(ClubSessionContext, String, ProgramTrackSummary)>(
        ValidationFailure(
          'Open or create a program before editing.',
          code: 'NO_ACTIVE_PROGRAM',
        ),
      );
    }
    final assignedGroupIds =
        _currentState.activeWeek?.assignedGroupIds ?? const <String>{};
    if (!ProgramPermissionPolicy.canEditProgramContent(
      ctx,
      active,
      assignedGroupIds: assignedGroupIds,
    )) {
      return const Err<(ClubSessionContext, String, ProgramTrackSummary)>(
        AuthorizationFailure(
          'Not authorized to edit this program.',
          code: 'FORBIDDEN',
        ),
      );
    }
    return Ok<(ClubSessionContext, String, ProgramTrackSummary)>((
      ctx,
      token,
      active,
    ));
  }

  void _emit(ProgramBuilderState next) {
    _currentState = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }
}
