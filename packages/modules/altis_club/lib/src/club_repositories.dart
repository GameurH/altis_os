import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';

import 'club_models.dart';

/// Repository contract for `public.clubs`, `public.training_groups`, and `public.group_memberships`.
abstract interface class ClubRosterRepository {
  Future<Result<ClubProfile>> fetchClub({
    required String accessToken,
    required String clubId,
  });

  Future<Result<List<TrainingGroupSummary>>> listTrainingGroups({
    required String accessToken,
    required String clubId,
    bool includeArchived = false,
  });

  Future<Result<TrainingGroupSummary>> createTrainingGroup({
    required String accessToken,
    required String clubId,
    required String name,
    required String disciplineTag,
    List<ScalingTier> supportedTiers = ScalingTier.values,
  });

  Future<Result<TrainingGroupSummary>> updateTrainingGroup({
    required String accessToken,
    required String clubId,
    required String groupId,
    String? name,
    String? disciplineTag,
    bool? isArchived,
  });

  Future<Result<List<GroupMemberRecord>>> listGroupRoster({
    required String accessToken,
    required String clubId,
    required String groupId,
  });

  Future<Result<GroupMemberRecord>> upsertGroupMember({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
    required GroupRole groupRole,
    ScalingTier assignedTier = ScalingTier.performance,
  });

  Future<Result<GroupMemberRecord>> updateAthleteTier({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
    required ScalingTier assignedTier,
  });

  Future<Result<void>> removeGroupMember({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
  });
}

/// Repository contract for `public.exercises` (global seeds + club-owned exercises).
abstract interface class ExerciseLibraryRepository {
  Future<Result<List<ExerciseItem>>> listExercises({
    required String accessToken,
    required String clubId,
    String? searchQuery,
    String? movementPattern,
    bool? recoveryOnly,
  });

  Future<Result<ExerciseItem>> createClubExercise({
    required String accessToken,
    required String clubId,
    required String name,
    required String movementPattern,
    List<String> equipment = const <String>[],
    List<String> cueBullets = const <String>[],
    String? mediaObjectPath,
    bool isRecoveryMovement = false,
  });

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
  });

  Future<Result<void>> deleteClubExercise({
    required String accessToken,
    required String clubId,
    required String exerciseId,
  });
}

/// Pure-Dart PostgREST implementation of [ClubRosterRepository].
final class SupabaseClubRosterRepository implements ClubRosterRepository {
  SupabaseClubRosterRepository({
    required this.config,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  final SupabaseEnvConfig config;
  final SupabaseHttpTransport _transport;

  @override
  Future<Result<ClubProfile>> fetchClub({
    required String accessToken,
    required String clubId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ClubProfile>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final uri = Uri.parse(
      '${config.restUri}/clubs?select=*&id=eq.$encodedClubId',
    );
    final res = await _send(
      method: 'GET',
      uri: uri,
      headers: _headers(accessToken),
    );
    return _decodeSingleRow(res, ClubProfile.fromJson, emptyAsNotFound: true);
  }

  @override
  Future<Result<List<TrainingGroupSummary>>> listTrainingGroups({
    required String accessToken,
    required String clubId,
    bool includeArchived = false,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<TrainingGroupSummary>>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final parts = <String>[
      'select=*',
      'club_id=eq.$encodedClubId',
      if (!includeArchived) 'is_archived=eq.false',
      'order=name.asc',
    ];
    final uri = Uri.parse(
      '${config.restUri}/training_groups?${parts.join('&')}',
    );
    final res = await _send(
      method: 'GET',
      uri: uri,
      headers: _headers(accessToken),
    );
    return _decodeRowList(res, TrainingGroupSummary.fromJson);
  }

  @override
  Future<Result<TrainingGroupSummary>> createTrainingGroup({
    required String accessToken,
    required String clubId,
    required String name,
    required String disciplineTag,
    List<ScalingTier> supportedTiers = ScalingTier.values,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<TrainingGroupSummary>(tokenError);

    final trimmedName = name.trim();
    final trimmedTag = disciplineTag.trim();
    if (trimmedName.isEmpty || trimmedTag.isEmpty) {
      return const Err<TrainingGroupSummary>(
        ValidationFailure(
          'Training group name and discipline tag are required.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }
    if (supportedTiers.isEmpty) {
      return const Err<TrainingGroupSummary>(
        ValidationFailure(
          'At least one scaling tier is required.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final payload = <String, Object?>{
      'club_id': clubId,
      'name': trimmedName,
      'discipline_tag': trimmedTag,
      'tier_schema': <String, Object?>{
        'schema_v': 1,
        'tiers': supportedTiers.map((t) => t.wireValue).toList(growable: false),
      },
      'is_archived': false,
    };

    final uri = Uri.parse('${config.restUri}/training_groups');
    final res = await _send(
      method: 'POST',
      uri: uri,
      headers: _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(res, TrainingGroupSummary.fromJson);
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
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<TrainingGroupSummary>(tokenError);

    final payload = <String, Object?>{};
    if (name != null) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) {
        return const Err<TrainingGroupSummary>(
          ValidationFailure(
            'Training group name must not be empty.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['name'] = trimmed;
    }
    if (disciplineTag != null) {
      final trimmed = disciplineTag.trim();
      if (trimmed.isEmpty) {
        return const Err<TrainingGroupSummary>(
          ValidationFailure(
            'Discipline tag must not be empty.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['discipline_tag'] = trimmed;
    }
    if (isArchived != null) {
      payload['is_archived'] = isArchived;
    }
    if (payload.isEmpty) {
      return const Err<TrainingGroupSummary>(
        ValidationFailure(
          'At least one field must be provided to update a training group.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final encodedGroupId = Uri.encodeQueryComponent(groupId);
    final uri = Uri.parse(
      '${config.restUri}/training_groups'
      '?id=eq.$encodedGroupId&club_id=eq.$encodedClubId',
    );
    final res = await _send(
      method: 'PATCH',
      uri: uri,
      headers: _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(
      res,
      TrainingGroupSummary.fromJson,
      emptyAsForbidden: true,
    );
  }

  @override
  Future<Result<List<GroupMemberRecord>>> listGroupRoster({
    required String accessToken,
    required String clubId,
    required String groupId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<GroupMemberRecord>>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final encodedGroupId = Uri.encodeQueryComponent(groupId);
    final uri = Uri.parse(
      '${config.restUri}/group_memberships'
      '?select=*&club_id=eq.$encodedClubId&group_id=eq.$encodedGroupId'
      '&order=joined_at.asc',
    );
    final res = await _send(
      method: 'GET',
      uri: uri,
      headers: _headers(accessToken),
    );
    return _decodeRowList(res, GroupMemberRecord.fromJson);
  }

  @override
  Future<Result<GroupMemberRecord>> upsertGroupMember({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
    required GroupRole groupRole,
    ScalingTier assignedTier = ScalingTier.performance,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<GroupMemberRecord>(tokenError);

    final payload = <String, Object?>{
      'club_id': clubId,
      'group_id': groupId,
      'user_id': userId,
      'group_role': groupRole.wireValue,
      'assigned_tier': assignedTier.wireValue,
    };

    final uri = Uri.parse(
      '${config.restUri}/group_memberships?on_conflict=group_id,user_id',
    );
    final res = await _send(
      method: 'POST',
      uri: uri,
      headers: _headers(
        accessToken,
        prefer: 'resolution=merge-duplicates,return=representation',
      ),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(res, GroupMemberRecord.fromJson);
  }

  @override
  Future<Result<GroupMemberRecord>> updateAthleteTier({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
    required ScalingTier assignedTier,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<GroupMemberRecord>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final encodedGroupId = Uri.encodeQueryComponent(groupId);
    final encodedUserId = Uri.encodeQueryComponent(userId);
    final uri = Uri.parse(
      '${config.restUri}/group_memberships'
      '?club_id=eq.$encodedClubId'
      '&group_id=eq.$encodedGroupId'
      '&user_id=eq.$encodedUserId'
      '&group_role=eq.athlete',
    );
    final res = await _send(
      method: 'PATCH',
      uri: uri,
      headers: _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(<String, Object?>{
        'assigned_tier': assignedTier.wireValue,
      }),
    );
    return _decodeSingleRow(
      res,
      GroupMemberRecord.fromJson,
      emptyAsForbidden: true,
    );
  }

  @override
  Future<Result<void>> removeGroupMember({
    required String accessToken,
    required String clubId,
    required String groupId,
    required String userId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final encodedGroupId = Uri.encodeQueryComponent(groupId);
    final encodedUserId = Uri.encodeQueryComponent(userId);
    final uri = Uri.parse(
      '${config.restUri}/group_memberships'
      '?club_id=eq.$encodedClubId'
      '&group_id=eq.$encodedGroupId'
      '&user_id=eq.$encodedUserId',
    );
    final res = await _send(
      method: 'DELETE',
      uri: uri,
      headers: _headers(accessToken, prefer: 'return=representation'),
    );
    return _decodeDeleted(res);
  }

  Map<String, String> _headers(String accessToken, {String? prefer}) =>
      _buildHeaders(config, accessToken, prefer: prefer);

  Future<Result<HttpResponseData>> _send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) => _safeSend(
    _transport,
    method: method,
    uri: uri,
    headers: headers,
    body: body,
  );
}

/// Pure-Dart PostgREST implementation of [ExerciseLibraryRepository].
final class SupabaseExerciseLibraryRepository
    implements ExerciseLibraryRepository {
  SupabaseExerciseLibraryRepository({
    required this.config,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  final SupabaseEnvConfig config;
  final SupabaseHttpTransport _transport;

  @override
  Future<Result<List<ExerciseItem>>> listExercises({
    required String accessToken,
    required String clubId,
    String? searchQuery,
    String? movementPattern,
    bool? recoveryOnly,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<ExerciseItem>>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final uri = Uri.parse(
      '${config.restUri}/exercises'
      '?select=*&or=(club_id.is.null,club_id.eq.$encodedClubId)'
      '&order=name.asc',
    );
    final res = await _send(
      method: 'GET',
      uri: uri,
      headers: _buildHeaders(config, accessToken),
    );
    final decoded = _decodeRowList(res, ExerciseItem.fromJson);
    if (decoded case Err<List<ExerciseItem>>(:final failure)) {
      return Err<List<ExerciseItem>>(failure);
    }

    final allItems = (decoded as Ok<List<ExerciseItem>>).value;
    final query = searchQuery?.trim().toLowerCase() ?? '';
    final patternFilter = movementPattern?.trim().toLowerCase() ?? '';

    // Filter in Dart so arbitrary user input can never inject into PostgREST `or=(...)`.
    final filtered = allItems
        .where((item) {
          if (recoveryOnly == true && !item.isRecoveryMovement) {
            return false;
          }
          if (patternFilter.isNotEmpty &&
              item.movementPattern.toLowerCase() != patternFilter) {
            return false;
          }
          if (query.isEmpty) return true;
          if (item.name.toLowerCase().contains(query)) return true;
          if (item.movementPattern.toLowerCase().contains(query)) return true;
          if (item.equipment.any((e) => e.toLowerCase().contains(query))) {
            return true;
          }
          return item.cues.bullets.any((b) => b.toLowerCase().contains(query));
        })
        .toList(growable: false);

    return Ok<List<ExerciseItem>>(List<ExerciseItem>.unmodifiable(filtered));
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
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ExerciseItem>(tokenError);

    final payloadResult = _buildExercisePayload(
      clubId: clubId,
      includeClubId: true,
      name: name,
      movementPattern: movementPattern,
      equipment: equipment,
      cueBullets: cueBullets,
      mediaObjectPath: mediaObjectPath,
      isRecoveryMovement: isRecoveryMovement,
    );
    if (payloadResult case Err<Map<String, Object?>>(:final failure)) {
      return Err<ExerciseItem>(failure);
    }

    final uri = Uri.parse('${config.restUri}/exercises');
    final res = await _send(
      method: 'POST',
      uri: uri,
      headers: _buildHeaders(
        config,
        accessToken,
        prefer: 'return=representation',
      ),
      body: jsonEncode((payloadResult as Ok<Map<String, Object?>>).value),
    );
    return _decodeSingleRow(res, ExerciseItem.fromJson);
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
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ExerciseItem>(tokenError);

    final payloadResult = _buildExercisePayload(
      clubId: clubId,
      includeClubId: false,
      name: name,
      movementPattern: movementPattern,
      equipment: equipment,
      cueBullets: cueBullets,
      mediaObjectPath: mediaObjectPath,
      isRecoveryMovement: isRecoveryMovement,
    );
    if (payloadResult case Err<Map<String, Object?>>(:final failure)) {
      return Err<ExerciseItem>(failure);
    }

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final encodedExerciseId = Uri.encodeQueryComponent(exerciseId);
    final uri = Uri.parse(
      '${config.restUri}/exercises'
      '?id=eq.$encodedExerciseId&club_id=eq.$encodedClubId',
    );
    final res = await _send(
      method: 'PATCH',
      uri: uri,
      headers: _buildHeaders(
        config,
        accessToken,
        prefer: 'return=representation',
      ),
      body: jsonEncode((payloadResult as Ok<Map<String, Object?>>).value),
    );
    return _decodeSingleRow(res, ExerciseItem.fromJson, emptyAsForbidden: true);
  }

  @override
  Future<Result<void>> deleteClubExercise({
    required String accessToken,
    required String clubId,
    required String exerciseId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final encodedClubId = Uri.encodeQueryComponent(clubId);
    final encodedExerciseId = Uri.encodeQueryComponent(exerciseId);
    final uri = Uri.parse(
      '${config.restUri}/exercises'
      '?id=eq.$encodedExerciseId&club_id=eq.$encodedClubId',
    );
    final res = await _send(
      method: 'DELETE',
      uri: uri,
      headers: _buildHeaders(
        config,
        accessToken,
        prefer: 'return=representation',
      ),
    );
    return _decodeDeleted(res);
  }

  Future<Result<HttpResponseData>> _send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) => _safeSend(
    _transport,
    method: method,
    uri: uri,
    headers: headers,
    body: body,
  );
}

Result<Map<String, Object?>> _buildExercisePayload({
  required String clubId,
  required bool includeClubId,
  required String name,
  required String movementPattern,
  required List<String> equipment,
  required List<String> cueBullets,
  required String? mediaObjectPath,
  required bool isRecoveryMovement,
}) {
  final trimmedName = name.trim();
  final trimmedPattern = movementPattern.trim();
  if (trimmedName.isEmpty || trimmedPattern.isEmpty) {
    return const Err<Map<String, Object?>>(
      ValidationFailure(
        'Exercise name and movement pattern are required.',
        code: 'VALIDATION_ERROR',
      ),
    );
  }

  final String? validatedMediaPath;
  try {
    validatedMediaPath = ExerciseItem.validateMediaObjectPath(
      mediaObjectPath,
      clubId,
    );
  } on FormatException catch (e) {
    return Err<Map<String, Object?>>(
      ValidationFailure(e.message, code: 'INVALID_MEDIA_PATH'),
    );
  }

  final cleanedEquipment = equipment
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList(growable: false);
  final cleanedBullets = cueBullets
      .map((b) => b.trim())
      .where((b) => b.isNotEmpty)
      .toList(growable: false);

  return Ok<Map<String, Object?>>(<String, Object?>{
    if (includeClubId) 'club_id': clubId,
    'name': trimmedName,
    'movement_pattern': trimmedPattern,
    'equipment': cleanedEquipment,
    'cues': <String, Object?>{'schema_v': 1, 'bullets': cleanedBullets},
    'media_object_path': validatedMediaPath,
    'is_recovery_movement': isRecoveryMovement,
  });
}

AuthorizationFailure? _validateToken(String accessToken) {
  if (accessToken.trim().isEmpty) {
    return const AuthorizationFailure(
      'Missing access token.',
      code: 'UNAUTHENTICATED',
    );
  }
  return null;
}

Map<String, String> _buildHeaders(
  SupabaseEnvConfig config,
  String accessToken, {
  String? prefer,
}) => <String, String>{
  'apikey': config.publishableKey,
  'authorization': 'Bearer $accessToken',
  'content-type': 'application/json',
  'accept': 'application/json',
  if (prefer != null) 'prefer': prefer,
};

Future<Result<HttpResponseData>> _safeSend(
  SupabaseHttpTransport transport, {
  required String method,
  required Uri uri,
  required Map<String, String> headers,
  String? body,
}) async {
  try {
    final response = await transport.send(
      method: method,
      uri: uri,
      headers: headers,
      body: body,
    );
    return Ok<HttpResponseData>(response);
  } on Exception catch (e) {
    return Err<HttpResponseData>(
      SyncFailure(
        'Network error: $e',
        code: 'NETWORK_ERROR',
        isRetryable: true,
      ),
    );
  }
}

Result<List<T>> _decodeRowList<T>(
  Result<HttpResponseData> responseResult,
  T Function(Map<String, Object?> json) parser,
) {
  if (responseResult case Err<HttpResponseData>(:final failure)) {
    return Err<List<T>>(failure);
  }
  final response = (responseResult as Ok<HttpResponseData>).value;
  if (response.statusCode < 200 || response.statusCode >= 300) {
    return Err<List<T>>(_mapHttpFailure(response));
  }

  try {
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      return const Err<List<Never>>(
        ValidationFailure(
          'Expected JSON array from PostgREST.',
          code: 'INVALID_RESPONSE',
        ),
      );
    }
    final items = <T>[];
    for (final raw in decoded) {
      if (raw is! Map) {
        return const Err<List<Never>>(
          ValidationFailure(
            'Expected JSON object element in PostgREST array.',
            code: 'INVALID_RESPONSE',
          ),
        );
      }
      final row = raw.map((k, v) => MapEntry(k.toString(), v));
      items.add(parser(row));
    }
    return Ok<List<T>>(List<T>.unmodifiable(items));
  } on FormatException catch (e) {
    return Err<List<T>>(ValidationFailure(e.message, code: 'INVALID_PAYLOAD'));
  }
}

Result<T> _decodeSingleRow<T>(
  Result<HttpResponseData> responseResult,
  T Function(Map<String, Object?> json) parser, {
  bool emptyAsForbidden = false,
  bool emptyAsNotFound = false,
}) {
  final listResult = _decodeRowList(responseResult, parser);
  if (listResult case Err<List<T>>(:final failure)) {
    return Err<T>(failure);
  }
  final rows = (listResult as Ok<List<T>>).value;
  if (rows.isEmpty) {
    if (emptyAsForbidden) {
      return const Err<Never>(
        AuthorizationFailure(
          'Target resource not found or mutation denied by club policy.',
          code: 'NOT_FOUND_OR_FORBIDDEN',
        ),
      );
    }
    if (emptyAsNotFound) {
      return const Err<Never>(
        ValidationFailure(
          'Requested resource was not found.',
          code: 'NOT_FOUND',
        ),
      );
    }
    return const Err<Never>(
      ValidationFailure(
        'Expected a returned row from PostgREST.',
        code: 'EMPTY_RESPONSE',
      ),
    );
  }
  return Ok<T>(rows.first);
}

Result<void> _decodeDeleted(Result<HttpResponseData> responseResult) {
  if (responseResult case Err<HttpResponseData>(:final failure)) {
    return Err<void>(failure);
  }
  final response = (responseResult as Ok<HttpResponseData>).value;
  if (response.statusCode < 200 || response.statusCode >= 300) {
    return Err<void>(_mapHttpFailure(response));
  }
  try {
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      return const Err<void>(
        ValidationFailure(
          'Expected JSON array from PostgREST DELETE.',
          code: 'INVALID_RESPONSE',
        ),
      );
    }
    if (decoded.isEmpty) {
      return const Err<void>(
        AuthorizationFailure(
          'Target resource not found or mutation denied by club policy.',
          code: 'NOT_FOUND_OR_FORBIDDEN',
        ),
      );
    }
    return const Ok<void>(null);
  } on FormatException catch (e) {
    return Err<void>(ValidationFailure(e.message, code: 'INVALID_PAYLOAD'));
  }
}

AltisFailure _mapHttpFailure(HttpResponseData response) {
  final message =
      _extractMessage(response.body) ??
      'Request failed (${response.statusCode}).';
  final code = 'HTTP_${response.statusCode}';
  return switch (response.statusCode) {
    401 || 403 => AuthorizationFailure(message, code: code),
    409 => ConflictFailure(message, code: code),
    400 || 404 || 422 => ValidationFailure(message, code: code),
    408 || 429 => SyncFailure(message, code: code, isRetryable: true),
    _ when response.statusCode >= 500 => SyncFailure(
      message,
      code: code,
      isRetryable: true,
    ),
    _ => SyncFailure(message, code: code, isRetryable: false),
  };
}

String? _extractMessage(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final msg = decoded['message'] ?? decoded['error'];
      if (msg is String && msg.isNotEmpty) return msg;
    }
  } on FormatException {
    return null;
  }
  return null;
}
