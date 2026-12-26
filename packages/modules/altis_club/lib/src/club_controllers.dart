import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:meta/meta.dart';

import 'club_models.dart';
import 'club_permission_policy.dart';
import 'club_repositories.dart';

/// Immutable UI/state snapshot for [ClubWorkspaceController].
@immutable
final class ClubWorkspaceState {
  const ClubWorkspaceState({
    this.club,
    this.groups = const <TrainingGroupSummary>[],
    this.selectedGroupId,
    this.rosterByGroupId = const <String, List<GroupMemberRecord>>{},
    this.isLoading = false,
    this.lastError,
  });

  final ClubProfile? club;
  final List<TrainingGroupSummary> groups;
  final String? selectedGroupId;
  final Map<String, List<GroupMemberRecord>> rosterByGroupId;
  final bool isLoading;
  final AltisFailure? lastError;

  ClubWorkspaceState copyWith({
    ClubProfile? club,
    List<TrainingGroupSummary>? groups,
    String? selectedGroupId,
    Map<String, List<GroupMemberRecord>>? rosterByGroupId,
    bool? isLoading,
    AltisFailure? lastError,
    bool clearError = false,
  }) => ClubWorkspaceState(
    club: club ?? this.club,
    groups: groups ?? this.groups,
    selectedGroupId: selectedGroupId ?? this.selectedGroupId,
    rosterByGroupId: rosterByGroupId ?? this.rosterByGroupId,
    isLoading: isLoading ?? this.isLoading,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );
}

/// Pure-Dart controller managing active club profile, training groups, rosters,
/// inline athlete scaling tier updates, and role-gated member invites.
final class ClubWorkspaceController {
  ClubWorkspaceController({
    required this.repository,
    required this.inviteGateway,
    required ClubSessionContext? Function() sessionContextProvider,
    required String? Function() accessTokenProvider,
  }) : _sessionContextProvider = sessionContextProvider,
       _accessTokenProvider = accessTokenProvider;

  final ClubRosterRepository repository;
  final ClubInviteGateway inviteGateway;
  final ClubSessionContext? Function() _sessionContextProvider;
  final String? Function() _accessTokenProvider;

  final StreamController<ClubWorkspaceState> _controller =
      StreamController<ClubWorkspaceState>.broadcast();

  ClubWorkspaceState _currentState = const ClubWorkspaceState();

  ClubWorkspaceState get currentState => _currentState;
  Stream<ClubWorkspaceState> get states => _controller.stream;

  Future<Result<ClubWorkspaceState>> loadWorkspace({
    bool includeArchived = false,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ClubWorkspaceState>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    _emit(_currentState.copyWith(isLoading: true, clearError: true));

    final clubRes = await repository.fetchClub(
      accessToken: token,
      clubId: ctx.clubId,
    );
    if (clubRes case Err<ClubProfile>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ClubWorkspaceState>(failure);
    }

    final groupsRes = await repository.listTrainingGroups(
      accessToken: token,
      clubId: ctx.clubId,
      includeArchived: includeArchived,
    );
    if (groupsRes case Err<List<TrainingGroupSummary>>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<ClubWorkspaceState>(failure);
    }

    final club = (clubRes as Ok<ClubProfile>).value;
    final visibleGroups = (groupsRes as Ok<List<TrainingGroupSummary>>).value
        .where((g) => ClubPermissionPolicy.canViewGroup(ctx, g.id))
        .toList(growable: false);

    final nextState = _currentState.copyWith(
      club: club,
      groups: List<TrainingGroupSummary>.unmodifiable(visibleGroups),
      isLoading: false,
      clearError: true,
    );
    _emit(nextState);
    return Ok<ClubWorkspaceState>(nextState);
  }

  Future<Result<List<GroupMemberRecord>>> selectGroup(String groupId) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<List<GroupMemberRecord>>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canViewGroup(ctx, groupId)) {
      const failure = AuthorizationFailure(
        'Not authorized to view this training group.',
        code: 'GROUP_FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<List<GroupMemberRecord>>(failure);
    }

    _emit(
      _currentState.copyWith(
        selectedGroupId: groupId,
        isLoading: true,
        clearError: true,
      ),
    );

    final rosterRes = await repository.listGroupRoster(
      accessToken: token,
      clubId: ctx.clubId,
      groupId: groupId,
    );
    if (rosterRes case Err<List<GroupMemberRecord>>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<List<GroupMemberRecord>>(failure);
    }

    final roster = (rosterRes as Ok<List<GroupMemberRecord>>).value;
    final nextMap = <String, List<GroupMemberRecord>>{
      ..._currentState.rosterByGroupId,
      groupId: List<GroupMemberRecord>.unmodifiable(roster),
    };
    _emit(
      _currentState.copyWith(
        selectedGroupId: groupId,
        rosterByGroupId: Map<String, List<GroupMemberRecord>>.unmodifiable(
          nextMap,
        ),
        isLoading: false,
        clearError: true,
      ),
    );
    return Ok<List<GroupMemberRecord>>(roster);
  }

  Future<Result<TrainingGroupSummary>> createGroup({
    required String name,
    required String disciplineTag,
    List<ScalingTier> supportedTiers = ScalingTier.values,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<TrainingGroupSummary>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canManageGroups(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may create training groups.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<TrainingGroupSummary>(failure);
    }

    final trimmedName = name.trim();
    final trimmedTag = disciplineTag.trim();
    if (trimmedName.isEmpty || trimmedTag.isEmpty) {
      const failure = ValidationFailure(
        'Training group name and discipline tag are required.',
        code: 'VALIDATION_ERROR',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<TrainingGroupSummary>(failure);
    }

    final res = await repository.createTrainingGroup(
      accessToken: token,
      clubId: ctx.clubId,
      name: trimmedName,
      disciplineTag: trimmedTag,
      supportedTiers: supportedTiers,
    );
    if (res case Err<TrainingGroupSummary>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<TrainingGroupSummary>(failure);
    }

    final created = (res as Ok<TrainingGroupSummary>).value;
    final nextGroups = <TrainingGroupSummary>[..._currentState.groups, created]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _emit(
      _currentState.copyWith(
        groups: List<TrainingGroupSummary>.unmodifiable(nextGroups),
        clearError: true,
      ),
    );
    return Ok<TrainingGroupSummary>(created);
  }

  Future<Result<TrainingGroupSummary>> setGroupArchived({
    required String groupId,
    required bool isArchived,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<TrainingGroupSummary>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canManageGroups(ctx)) {
      const failure = AuthorizationFailure(
        'Only club_owner or head_coach may archive training groups.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<TrainingGroupSummary>(failure);
    }

    final res = await repository.updateTrainingGroup(
      accessToken: token,
      clubId: ctx.clubId,
      groupId: groupId,
      isArchived: isArchived,
    );
    if (res case Err<TrainingGroupSummary>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<TrainingGroupSummary>(failure);
    }

    final updated = (res as Ok<TrainingGroupSummary>).value;
    final nextGroups = _currentState.groups
        .map((g) => g.id == updated.id ? updated : g)
        .toList(growable: false);
    _emit(
      _currentState.copyWith(
        groups: List<TrainingGroupSummary>.unmodifiable(nextGroups),
        clearError: true,
      ),
    );
    return Ok<TrainingGroupSummary>(updated);
  }

  Future<Result<GroupMemberRecord>> upsertGroupMember({
    required String groupId,
    required String userId,
    required GroupRole groupRole,
    ScalingTier assignedTier = ScalingTier.performance,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<GroupMemberRecord>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canManageGroupMember(
      ctx,
      groupId: groupId,
      targetGroupRole: groupRole,
    )) {
      const failure = AuthorizationFailure(
        'Not authorized to manage this group member role.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<GroupMemberRecord>(failure);
    }

    final res = await repository.upsertGroupMember(
      accessToken: token,
      clubId: ctx.clubId,
      groupId: groupId,
      userId: userId,
      groupRole: groupRole,
      assignedTier: assignedTier,
    );
    if (res case Err<GroupMemberRecord>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<GroupMemberRecord>(failure);
    }

    final member = (res as Ok<GroupMemberRecord>).value;
    _putRosterMember(groupId, member);
    return Ok<GroupMemberRecord>(member);
  }

  Future<Result<GroupMemberRecord>> updateAthleteTier({
    required String groupId,
    required String userId,
    required ScalingTier assignedTier,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<GroupMemberRecord>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canManageGroupMember(
      ctx,
      groupId: groupId,
      targetGroupRole: GroupRole.athlete,
    )) {
      const failure = AuthorizationFailure(
        'Not authorized to update athlete scaling tiers in this group.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<GroupMemberRecord>(failure);
    }

    final res = await repository.updateAthleteTier(
      accessToken: token,
      clubId: ctx.clubId,
      groupId: groupId,
      userId: userId,
      assignedTier: assignedTier,
    );
    if (res case Err<GroupMemberRecord>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<GroupMemberRecord>(failure);
    }

    final updated = (res as Ok<GroupMemberRecord>).value;
    _putRosterMember(groupId, updated);
    return Ok<GroupMemberRecord>(updated);
  }

  Future<Result<void>> removeGroupMember({
    required String groupId,
    required String userId,
    required GroupRole targetGroupRole,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canManageGroupMember(
      ctx,
      groupId: groupId,
      targetGroupRole: targetGroupRole,
    )) {
      const failure = AuthorizationFailure(
        'Not authorized to remove this group member.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<void>(failure);
    }

    final res = await repository.removeGroupMember(
      accessToken: token,
      clubId: ctx.clubId,
      groupId: groupId,
      userId: userId,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final existing =
        _currentState.rosterByGroupId[groupId] ?? const <GroupMemberRecord>[];
    final nextRoster = existing
        .where((m) => m.userId != userId)
        .toList(growable: false);
    final nextMap = <String, List<GroupMemberRecord>>{
      ..._currentState.rosterByGroupId,
      groupId: List<GroupMemberRecord>.unmodifiable(nextRoster),
    };
    _emit(
      _currentState.copyWith(
        rosterByGroupId: Map<String, List<GroupMemberRecord>>.unmodifiable(
          nextMap,
        ),
        clearError: true,
      ),
    );
    return const Ok<void>(null);
  }

  Future<Result<CreatedClubInvite>> inviteMember({
    required String email,
    required ClubRole role,
    String? groupId,
    int expiresInHours = 72,
  }) async {
    final session = _requireSession();
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<CreatedClubInvite>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canInviteRole(ctx, role)) {
      const failure = AuthorizationFailure(
        'Not authorized to invite this club role.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<CreatedClubInvite>(failure);
    }

    final res = await inviteGateway.createInvite(
      accessToken: token,
      clubId: ctx.clubId,
      email: email,
      role: role,
      groupId: groupId,
      expiresInHours: expiresInHours,
    );
    if (res case Err<CreatedClubInvite>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<CreatedClubInvite>(failure);
    }
    _emit(_currentState.copyWith(clearError: true));
    return res;
  }

  Future<void> dispose() => _controller.close();

  void _putRosterMember(String groupId, GroupMemberRecord member) {
    final existing =
        _currentState.rosterByGroupId[groupId] ?? const <GroupMemberRecord>[];
    final updated = <GroupMemberRecord>[];
    var replaced = false;
    for (final current in existing) {
      if (current.userId == member.userId) {
        updated.add(member);
        replaced = true;
      } else {
        updated.add(current);
      }
    }
    if (!replaced) {
      updated.add(member);
    }
    final nextMap = <String, List<GroupMemberRecord>>{
      ..._currentState.rosterByGroupId,
      groupId: List<GroupMemberRecord>.unmodifiable(updated),
    };
    _emit(
      _currentState.copyWith(
        rosterByGroupId: Map<String, List<GroupMemberRecord>>.unmodifiable(
          nextMap,
        ),
        clearError: true,
      ),
    );
  }

  Result<(ClubSessionContext, String)> _requireSession() =>
      _requireActiveSession(_sessionContextProvider, _accessTokenProvider);

  void _emit(ClubWorkspaceState next) {
    _currentState = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }
}

/// Immutable UI/state snapshot for [ExerciseLibraryController].
@immutable
final class ExerciseLibraryState {
  const ExerciseLibraryState({
    this.exercises = const <ExerciseItem>[],
    this.searchQuery = '',
    this.movementPatternFilter,
    this.recoveryOnly = false,
    this.isLoading = false,
    this.lastError,
  });

  final List<ExerciseItem> exercises;
  final String searchQuery;
  final String? movementPatternFilter;
  final bool recoveryOnly;
  final bool isLoading;
  final AltisFailure? lastError;

  ExerciseLibraryState copyWith({
    List<ExerciseItem>? exercises,
    String? searchQuery,
    String? movementPatternFilter,
    bool clearPatternFilter = false,
    bool? recoveryOnly,
    bool? isLoading,
    AltisFailure? lastError,
    bool clearError = false,
  }) => ExerciseLibraryState(
    exercises: exercises ?? this.exercises,
    searchQuery: searchQuery ?? this.searchQuery,
    movementPatternFilter: clearPatternFilter
        ? null
        : (movementPatternFilter ?? this.movementPatternFilter),
    recoveryOnly: recoveryOnly ?? this.recoveryOnly,
    isLoading: isLoading ?? this.isLoading,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );
}

/// Pure-Dart controller managing searchable read-only global seed exercises and
/// club-owned exercise CRUD.
final class ExerciseLibraryController {
  ExerciseLibraryController({
    required this.repository,
    required ClubSessionContext? Function() sessionContextProvider,
    required String? Function() accessTokenProvider,
  }) : _sessionContextProvider = sessionContextProvider,
       _accessTokenProvider = accessTokenProvider;

  final ExerciseLibraryRepository repository;
  final ClubSessionContext? Function() _sessionContextProvider;
  final String? Function() _accessTokenProvider;

  final StreamController<ExerciseLibraryState> _controller =
      StreamController<ExerciseLibraryState>.broadcast();

  ExerciseLibraryState _currentState = const ExerciseLibraryState();

  ExerciseLibraryState get currentState => _currentState;
  Stream<ExerciseLibraryState> get states => _controller.stream;

  Future<Result<List<ExerciseItem>>> loadExercises({
    String? searchQuery,
    String? movementPattern,
    bool? recoveryOnly,
  }) async {
    final session = _requireActiveSession(
      _sessionContextProvider,
      _accessTokenProvider,
    );
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<List<ExerciseItem>>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    final nextQuery = searchQuery ?? _currentState.searchQuery;
    final nextPattern = movementPattern ?? _currentState.movementPatternFilter;
    final nextRecovery = recoveryOnly ?? _currentState.recoveryOnly;

    _emit(
      _currentState.copyWith(
        searchQuery: nextQuery,
        movementPatternFilter: nextPattern,
        clearPatternFilter: movementPattern != null && movementPattern.isEmpty,
        recoveryOnly: nextRecovery,
        isLoading: true,
        clearError: true,
      ),
    );

    final res = await repository.listExercises(
      accessToken: token,
      clubId: ctx.clubId,
      searchQuery: nextQuery,
      movementPattern: (nextPattern == null || nextPattern.trim().isEmpty)
          ? null
          : nextPattern,
      recoveryOnly: nextRecovery ? true : null,
    );
    if (res case Err<List<ExerciseItem>>(:final failure)) {
      _emit(_currentState.copyWith(isLoading: false, lastError: failure));
      return Err<List<ExerciseItem>>(failure);
    }

    final exercises = (res as Ok<List<ExerciseItem>>).value;
    _emit(
      _currentState.copyWith(
        exercises: List<ExerciseItem>.unmodifiable(exercises),
        isLoading: false,
        clearError: true,
      ),
    );
    return Ok<List<ExerciseItem>>(exercises);
  }

  Future<Result<ExerciseItem>> createExercise({
    required String name,
    required String movementPattern,
    List<String> equipment = const <String>[],
    List<String> cueBullets = const <String>[],
    String? mediaObjectPath,
    bool isRecoveryMovement = false,
  }) async {
    final session = _requireActiveSession(
      _sessionContextProvider,
      _accessTokenProvider,
    );
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ExerciseItem>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canManageClubExercises(ctx)) {
      const failure = AuthorizationFailure(
        'Only coaches may create club exercises.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ExerciseItem>(failure);
    }

    final res = await repository.createClubExercise(
      accessToken: token,
      clubId: ctx.clubId,
      name: name,
      movementPattern: movementPattern,
      equipment: equipment,
      cueBullets: cueBullets,
      mediaObjectPath: mediaObjectPath,
      isRecoveryMovement: isRecoveryMovement,
    );
    if (res case Err<ExerciseItem>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ExerciseItem>(failure);
    }

    final created = (res as Ok<ExerciseItem>).value;
    await loadExercises();
    return Ok<ExerciseItem>(created);
  }

  Future<Result<ExerciseItem>> updateExercise({
    required ExerciseItem existing,
    required String name,
    required String movementPattern,
    List<String> equipment = const <String>[],
    List<String> cueBullets = const <String>[],
    String? mediaObjectPath,
    bool isRecoveryMovement = false,
  }) async {
    final session = _requireActiveSession(
      _sessionContextProvider,
      _accessTokenProvider,
    );
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ExerciseItem>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canEditExercise(ctx, existing)) {
      const failure = AuthorizationFailure(
        'Global seed and cross-club exercises are read-only.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<ExerciseItem>(failure);
    }

    final res = await repository.updateClubExercise(
      accessToken: token,
      clubId: ctx.clubId,
      exerciseId: existing.id,
      name: name,
      movementPattern: movementPattern,
      equipment: equipment,
      cueBullets: cueBullets,
      mediaObjectPath: mediaObjectPath,
      isRecoveryMovement: isRecoveryMovement,
    );
    if (res case Err<ExerciseItem>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<ExerciseItem>(failure);
    }

    final updated = (res as Ok<ExerciseItem>).value;
    final nextList =
        _currentState.exercises
            .map((e) => e.id == updated.id ? updated : e)
            .toList(growable: false)
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    _emit(
      _currentState.copyWith(
        exercises: List<ExerciseItem>.unmodifiable(nextList),
        clearError: true,
      ),
    );
    return Ok<ExerciseItem>(updated);
  }

  Future<Result<void>> deleteExercise(ExerciseItem existing) async {
    final session = _requireActiveSession(
      _sessionContextProvider,
      _accessTokenProvider,
    );
    if (session case Err<(ClubSessionContext, String)>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }
    final (ctx, token) = (session as Ok<(ClubSessionContext, String)>).value;

    if (!ClubPermissionPolicy.canEditExercise(ctx, existing)) {
      const failure = AuthorizationFailure(
        'Global seed and cross-club exercises are read-only.',
        code: 'FORBIDDEN',
      );
      _emit(_currentState.copyWith(lastError: failure));
      return const Err<void>(failure);
    }

    final res = await repository.deleteClubExercise(
      accessToken: token,
      clubId: ctx.clubId,
      exerciseId: existing.id,
    );
    if (res case Err<void>(:final failure)) {
      _emit(_currentState.copyWith(lastError: failure));
      return Err<void>(failure);
    }

    final nextList = _currentState.exercises
        .where((e) => e.id != existing.id)
        .toList(growable: false);
    _emit(
      _currentState.copyWith(
        exercises: List<ExerciseItem>.unmodifiable(nextList),
        clearError: true,
      ),
    );
    return const Ok<void>(null);
  }

  Future<void> dispose() => _controller.close();

  void _emit(ExerciseLibraryState next) {
    _currentState = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }
}

Result<(ClubSessionContext, String)> _requireActiveSession(
  ClubSessionContext? Function() sessionContextProvider,
  String? Function() accessTokenProvider,
) {
  final ctx = sessionContextProvider();
  final token = accessTokenProvider();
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
