import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';

import 'program_models.dart';

/// Repository contract for Coach Studio multi-category program authoring over
/// `programs`, `program_weeks`, `program_assignments`, `workout_templates`,
/// `workout_blocks`, and `block_items`.
abstract interface class ProgramAuthoringRepository {
  Future<Result<List<ProgramTrackSummary>>> listPrograms({
    required String accessToken,
    required String clubId,
    ProgramCategory? category,
    ProgramStatus? status,
  });

  Future<Result<ProgramTrackSummary>> fetchProgram({
    required String accessToken,
    required String clubId,
    required String programId,
  });

  Future<Result<ProgramTrackSummary>> createProgram({
    required String accessToken,
    required String clubId,
    required String title,
    required ProgramCategory category,
    String description = '',
    bool requiresNonMedicalAck = false,
  });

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
  });

  Future<Result<void>> deleteProgram({
    required String accessToken,
    required String clubId,
    required String programId,
  });

  Future<Result<List<ProgramAssignment>>> listAssignments({
    required String accessToken,
    required String clubId,
    required String programId,
  });

  Future<Result<ProgramAssignment>> assignProgramToGroup({
    required String accessToken,
    required String clubId,
    required String programId,
    required String groupId,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
  });

  Future<Result<void>> removeAssignment({
    required String accessToken,
    required String clubId,
    required String assignmentId,
  });

  Future<Result<List<ProgramWeek>>> listWeeks({
    required String accessToken,
    required String clubId,
    required String programId,
  });

  Future<Result<ProgramWeek>> createWeek({
    required String accessToken,
    required String clubId,
    required String programId,
    required int weekNumber,
    String phaseLabel = 'Accumulation',
    double deloadFactor = 1.0,
  });

  Future<Result<ProgramWeek>> updateWeek({
    required String accessToken,
    required String clubId,
    required String weekId,
    String? phaseLabel,
    double? deloadFactor,
  });

  Future<Result<List<WorkoutTemplate>>> listWeekTemplates({
    required String accessToken,
    required String clubId,
    required String programWeekId,
    ProgramCategory? programCategory,
  });

  Future<Result<WorkoutTemplate>> createWorkoutTemplate({
    required String accessToken,
    required String clubId,
    required String programWeekId,
    required int dayOfWeek,
    required String title,
    int estimatedMinutes = 60,
    String coachBrief = '',
    ProgramCategory? programCategory,
  });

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
  });

  Future<Result<void>> deleteWorkoutTemplate({
    required String accessToken,
    required String clubId,
    required String templateId,
  });

  Future<Result<WorkoutBlock>> upsertWorkoutBlock({
    required String accessToken,
    required String clubId,
    required WorkoutBlock block,
  });

  Future<Result<void>> reorderWorkoutBlocks({
    required String accessToken,
    required String clubId,
    required String workoutTemplateId,
    required List<String> orderedBlockIds,
  });

  Future<Result<void>> deleteWorkoutBlock({
    required String accessToken,
    required String clubId,
    required String blockId,
  });

  Future<Result<BlockItem>> upsertBlockItem({
    required String accessToken,
    required String clubId,
    required BlockItem item,
  });

  Future<Result<void>> reorderBlockItems({
    required String accessToken,
    required String clubId,
    required String workoutBlockId,
    required List<String> orderedItemIds,
  });

  Future<Result<void>> deleteBlockItem({
    required String accessToken,
    required String clubId,
    required String itemId,
  });
}

/// Pure-Dart PostgREST implementation of [ProgramAuthoringRepository].
final class SupabaseProgramAuthoringRepository
    implements ProgramAuthoringRepository {
  SupabaseProgramAuthoringRepository({
    required this.config,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  final SupabaseEnvConfig config;
  final SupabaseHttpTransport _transport;

  @override
  Future<Result<List<ProgramTrackSummary>>> listPrograms({
    required String accessToken,
    required String clubId,
    ProgramCategory? category,
    ProgramStatus? status,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<ProgramTrackSummary>>(tokenError);

    final parts = <String>[
      'select=*',
      'club_id=eq.${Uri.encodeQueryComponent(clubId)}',
      if (category != null) 'category=eq.${category.wireValue}',
      if (status != null) 'status=eq.${status.wireValue}',
      'order=updated_at.desc',
    ];
    final uri = Uri.parse('${config.restUri}/programs?${parts.join('&')}');
    final res = await _send('GET', uri, _headers(accessToken));
    return _decodeRowList(res, ProgramTrackSummary.fromJson);
  }

  @override
  Future<Result<ProgramTrackSummary>> fetchProgram({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ProgramTrackSummary>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/programs'
      '?select=*&id=eq.${Uri.encodeQueryComponent(programId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send('GET', uri, _headers(accessToken));
    return _decodeSingleRow(
      res,
      ProgramTrackSummary.fromJson,
      emptyAsNotFound: true,
    );
  }

  @override
  Future<Result<ProgramTrackSummary>> createProgram({
    required String accessToken,
    required String clubId,
    required String title,
    required ProgramCategory category,
    String description = '',
    bool requiresNonMedicalAck = false,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ProgramTrackSummary>(tokenError);

    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return const Err<ProgramTrackSummary>(
        ValidationFailure(
          'Program title is required.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final payload = <String, Object?>{
      'club_id': clubId,
      'category': category.wireValue,
      'title': trimmedTitle,
      'description': description.trim(),
      'requires_non_medical_ack':
          requiresNonMedicalAck || category.requiresNonMedicalBoundary,
      'version': 1,
      'status': ProgramStatus.draft.wireValue,
    };

    final uri = Uri.parse('${config.restUri}/programs');
    final res = await _send(
      'POST',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(res, ProgramTrackSummary.fromJson);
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
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ProgramTrackSummary>(tokenError);
    if (expectedVersion < 1) {
      return const Err<ProgramTrackSummary>(
        ValidationFailure(
          'expectedVersion must be >= 1.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final payload = <String, Object?>{'version': expectedVersion + 1};
    if (title != null) {
      final trimmed = title.trim();
      if (trimmed.isEmpty) {
        return const Err<ProgramTrackSummary>(
          ValidationFailure(
            'Program title must not be empty.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['title'] = trimmed;
    }
    if (description != null) {
      payload['description'] = description.trim();
    }
    if (category != null) {
      payload['category'] = category.wireValue;
      if (category.requiresNonMedicalBoundary) {
        payload['requires_non_medical_ack'] = true;
      }
    }
    if (requiresNonMedicalAck != null &&
        !(category?.requiresNonMedicalBoundary ?? false)) {
      payload['requires_non_medical_ack'] = requiresNonMedicalAck;
    }
    if (status != null) {
      payload['status'] = status.wireValue;
    }

    final encodedId = Uri.encodeQueryComponent(programId);
    final encodedClub = Uri.encodeQueryComponent(clubId);
    final uri = Uri.parse(
      '${config.restUri}/programs'
      '?id=eq.$encodedId&club_id=eq.$encodedClub&version=eq.$expectedVersion',
    );
    final res = await _send(
      'PATCH',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeVersionedRow(
      responseResult: res,
      parser: ProgramTrackSummary.fromJson,
      table: 'programs',
      accessToken: accessToken,
      clubId: clubId,
      recordId: programId,
      expectedVersion: expectedVersion,
    );
  }

  @override
  Future<Result<void>> deleteProgram({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/programs'
      '?id=eq.${Uri.encodeQueryComponent(programId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send(
      'DELETE',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
    );
    return _decodeDeleted(res);
  }

  @override
  Future<Result<List<ProgramAssignment>>> listAssignments({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<ProgramAssignment>>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/program_assignments'
      '?select=*&club_id=eq.${Uri.encodeQueryComponent(clubId)}'
      '&program_id=eq.${Uri.encodeQueryComponent(programId)}'
      '&order=starts_on.desc',
    );
    final res = await _send('GET', uri, _headers(accessToken));
    return _decodeRowList(res, ProgramAssignment.fromJson);
  }

  @override
  Future<Result<ProgramAssignment>> assignProgramToGroup({
    required String accessToken,
    required String clubId,
    required String programId,
    required String groupId,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ProgramAssignment>(tokenError);

    try {
      ProgramAssignment.validateDateRange(startsOn: startsOn, endsOn: endsOn);
    } on FormatException catch (e) {
      return Err<ProgramAssignment>(
        ValidationFailure(e.message, code: 'INVALID_DATE_RANGE'),
      );
    }

    final payload = <String, Object?>{
      'club_id': clubId,
      'program_id': programId,
      'group_id': groupId,
      'starts_on': startsOn,
      if (endsOn != null) 'ends_on': endsOn,
      'active_week_offset': activeWeekOffset,
    };
    final uri = Uri.parse('${config.restUri}/program_assignments');
    final res = await _send(
      'POST',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(res, ProgramAssignment.fromJson);
  }

  @override
  Future<Result<void>> removeAssignment({
    required String accessToken,
    required String clubId,
    required String assignmentId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/program_assignments'
      '?id=eq.${Uri.encodeQueryComponent(assignmentId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send(
      'DELETE',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
    );
    return _decodeDeleted(res);
  }

  @override
  Future<Result<List<ProgramWeek>>> listWeeks({
    required String accessToken,
    required String clubId,
    required String programId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<ProgramWeek>>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/program_weeks'
      '?select=*&club_id=eq.${Uri.encodeQueryComponent(clubId)}'
      '&program_id=eq.${Uri.encodeQueryComponent(programId)}'
      '&order=week_number.asc',
    );
    final res = await _send('GET', uri, _headers(accessToken));
    return _decodeRowList(res, ProgramWeek.fromJson);
  }

  @override
  Future<Result<ProgramWeek>> createWeek({
    required String accessToken,
    required String clubId,
    required String programId,
    required int weekNumber,
    String phaseLabel = 'Accumulation',
    double deloadFactor = 1.0,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ProgramWeek>(tokenError);
    if (weekNumber < 1) {
      return const Err<ProgramWeek>(
        ValidationFailure('weekNumber must be >= 1.', code: 'VALIDATION_ERROR'),
      );
    }
    try {
      LoadCalculator.validateDeloadFactor(deloadFactor);
    } on ArgumentError catch (e) {
      return Err<ProgramWeek>(
        ValidationFailure(
          e.message?.toString() ?? 'Invalid deload factor.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final trimmedLabel = phaseLabel.trim();
    if (trimmedLabel.isEmpty) {
      return const Err<ProgramWeek>(
        ValidationFailure(
          'phaseLabel must not be empty.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final payload = <String, Object?>{
      'club_id': clubId,
      'program_id': programId,
      'week_number': weekNumber,
      'phase_label': trimmedLabel,
      'deload_factor': deloadFactor,
    };
    final uri = Uri.parse('${config.restUri}/program_weeks');
    final res = await _send(
      'POST',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(res, ProgramWeek.fromJson);
  }

  @override
  Future<Result<ProgramWeek>> updateWeek({
    required String accessToken,
    required String clubId,
    required String weekId,
    String? phaseLabel,
    double? deloadFactor,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<ProgramWeek>(tokenError);

    final payload = <String, Object?>{};
    if (phaseLabel != null) {
      final trimmed = phaseLabel.trim();
      if (trimmed.isEmpty) {
        return const Err<ProgramWeek>(
          ValidationFailure(
            'phaseLabel must not be empty.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['phase_label'] = trimmed;
    }
    if (deloadFactor != null) {
      try {
        LoadCalculator.validateDeloadFactor(deloadFactor);
      } on ArgumentError catch (e) {
        return Err<ProgramWeek>(
          ValidationFailure(
            e.message?.toString() ?? 'Invalid deload factor.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['deload_factor'] = deloadFactor;
    }
    if (payload.isEmpty) {
      return const Err<ProgramWeek>(
        ValidationFailure(
          'Provide at least one field to update.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final uri = Uri.parse(
      '${config.restUri}/program_weeks'
      '?id=eq.${Uri.encodeQueryComponent(weekId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send(
      'PATCH',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(res, ProgramWeek.fromJson, emptyAsForbidden: true);
  }

  @override
  Future<Result<List<WorkoutTemplate>>> listWeekTemplates({
    required String accessToken,
    required String clubId,
    required String programWeekId,
    ProgramCategory? programCategory,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<List<WorkoutTemplate>>(tokenError);

    const selectClause = '*,workout_blocks(*,block_items(*))';
    final uri = Uri.parse(
      '${config.restUri}/workout_templates'
      '?select=$selectClause'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}'
      '&program_week_id=eq.${Uri.encodeQueryComponent(programWeekId)}'
      '&order=day_of_week.asc',
    );
    final res = await _send('GET', uri, _headers(accessToken));
    final parsed = _decodeRowList(
      res,
      (row) => WorkoutTemplate.fromJson(_injectCategory(row, programCategory)),
    );
    if (parsed case Ok<List<WorkoutTemplate>>(:final value)) {
      final sorted = [...value]
        ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
      return Ok<List<WorkoutTemplate>>(
        List<WorkoutTemplate>.unmodifiable(sorted),
      );
    }
    return parsed;
  }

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
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<WorkoutTemplate>(tokenError);

    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return const Err<WorkoutTemplate>(
        ValidationFailure(
          'Workout template title is required.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }
    if (dayOfWeek < 1 || dayOfWeek > 7) {
      return const Err<WorkoutTemplate>(
        ValidationFailure(
          'dayOfWeek must be between 1 and 7.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }
    if (estimatedMinutes <= 0) {
      return const Err<WorkoutTemplate>(
        ValidationFailure(
          'estimatedMinutes must be > 0.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final payload = <String, Object?>{
      'club_id': clubId,
      'program_week_id': programWeekId,
      'day_of_week': dayOfWeek,
      'title': trimmedTitle,
      'estimated_minutes': estimatedMinutes,
      'coach_brief': coachBrief.trim(),
      'version': 1,
    };
    final uri = Uri.parse('${config.restUri}/workout_templates');
    final res = await _send(
      'POST',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeSingleRow(
      res,
      (row) => WorkoutTemplate.fromJson(_injectCategory(row, programCategory)),
    );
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
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<WorkoutTemplate>(tokenError);
    if (expectedVersion < 1) {
      return const Err<WorkoutTemplate>(
        ValidationFailure(
          'expectedVersion must be >= 1.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final payload = <String, Object?>{'version': expectedVersion + 1};
    if (dayOfWeek != null) {
      if (dayOfWeek < 1 || dayOfWeek > 7) {
        return const Err<WorkoutTemplate>(
          ValidationFailure(
            'dayOfWeek must be between 1 and 7.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['day_of_week'] = dayOfWeek;
    }
    if (title != null) {
      final trimmed = title.trim();
      if (trimmed.isEmpty) {
        return const Err<WorkoutTemplate>(
          ValidationFailure(
            'Workout template title must not be empty.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['title'] = trimmed;
    }
    if (estimatedMinutes != null) {
      if (estimatedMinutes <= 0) {
        return const Err<WorkoutTemplate>(
          ValidationFailure(
            'estimatedMinutes must be > 0.',
            code: 'VALIDATION_ERROR',
          ),
        );
      }
      payload['estimated_minutes'] = estimatedMinutes;
    }
    if (coachBrief != null) {
      payload['coach_brief'] = coachBrief.trim();
    }

    final uri = Uri.parse(
      '${config.restUri}/workout_templates'
      '?id=eq.${Uri.encodeQueryComponent(templateId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}'
      '&version=eq.$expectedVersion',
    );
    final res = await _send(
      'PATCH',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
      body: jsonEncode(payload),
    );
    return _decodeVersionedRow(
      responseResult: res,
      parser: (row) =>
          WorkoutTemplate.fromJson(_injectCategory(row, programCategory)),
      table: 'workout_templates',
      accessToken: accessToken,
      clubId: clubId,
      recordId: templateId,
      expectedVersion: expectedVersion,
    );
  }

  @override
  Future<Result<void>> deleteWorkoutTemplate({
    required String accessToken,
    required String clubId,
    required String templateId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/workout_templates'
      '?id=eq.${Uri.encodeQueryComponent(templateId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send(
      'DELETE',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
    );
    return _decodeDeleted(res);
  }

  @override
  Future<Result<WorkoutBlock>> upsertWorkoutBlock({
    required String accessToken,
    required String clubId,
    required WorkoutBlock block,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<WorkoutBlock>(tokenError);
    if (block.clubId != clubId) {
      return const Err<WorkoutBlock>(
        AuthorizationFailure(
          'WorkoutBlock clubId does not match active club.',
          code: 'CROSS_CLUB_FORBIDDEN',
        ),
      );
    }
    if (block.title.trim().isEmpty) {
      return const Err<WorkoutBlock>(
        ValidationFailure(
          'Workout block title is required.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    final uri = Uri.parse('${config.restUri}/workout_blocks?on_conflict=id');
    final res = await _send(
      'POST',
      uri,
      _headers(
        accessToken,
        prefer: 'resolution=merge-duplicates,return=representation',
      ),
      body: jsonEncode(block.toRowJson()),
    );
    return _decodeSingleRow(res, WorkoutBlock.fromJson);
  }

  @override
  Future<Result<void>> reorderWorkoutBlocks({
    required String accessToken,
    required String clubId,
    required String workoutTemplateId,
    required List<String> orderedBlockIds,
  }) => _reorderChildren(
    accessToken: accessToken,
    clubId: clubId,
    table: 'workout_blocks',
    parentColumn: 'workout_template_id',
    parentId: workoutTemplateId,
    orderedIds: orderedBlockIds,
  );

  @override
  Future<Result<void>> deleteWorkoutBlock({
    required String accessToken,
    required String clubId,
    required String blockId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/workout_blocks'
      '?id=eq.${Uri.encodeQueryComponent(blockId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send(
      'DELETE',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
    );
    return _decodeDeleted(res);
  }

  @override
  Future<Result<BlockItem>> upsertBlockItem({
    required String accessToken,
    required String clubId,
    required BlockItem item,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<BlockItem>(tokenError);
    if (item.clubId != clubId) {
      return const Err<BlockItem>(
        AuthorizationFailure(
          'BlockItem clubId does not match active club.',
          code: 'CROSS_CLUB_FORBIDDEN',
        ),
      );
    }

    // Eagerly validate every scaling_variants entry before hitting the network.
    try {
      for (final override in item.scalingVariants.values) {
        ScalingResolver.resolvePrescription(
          base: item.prescription,
          override: override,
        );
      }
      // Also verify reserved-key protection on serialization.
      final rowPayload = item.toRowJson();
      final uri = Uri.parse('${config.restUri}/block_items?on_conflict=id');
      final res = await _send(
        'POST',
        uri,
        _headers(
          accessToken,
          prefer: 'resolution=merge-duplicates,return=representation',
        ),
        body: jsonEncode(rowPayload),
      );
      return _decodeSingleRow(res, BlockItem.fromJson);
    } on FormatException catch (e) {
      return Err<BlockItem>(
        ValidationFailure(e.message, code: 'INVALID_SCALING_VARIANT'),
      );
    }
  }

  @override
  Future<Result<void>> reorderBlockItems({
    required String accessToken,
    required String clubId,
    required String workoutBlockId,
    required List<String> orderedItemIds,
  }) => _reorderChildren(
    accessToken: accessToken,
    clubId: clubId,
    table: 'block_items',
    parentColumn: 'workout_block_id',
    parentId: workoutBlockId,
    orderedIds: orderedItemIds,
  );

  @override
  Future<Result<void>> deleteBlockItem({
    required String accessToken,
    required String clubId,
    required String itemId,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);

    final uri = Uri.parse(
      '${config.restUri}/block_items'
      '?id=eq.${Uri.encodeQueryComponent(itemId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final res = await _send(
      'DELETE',
      uri,
      _headers(accessToken, prefer: 'return=representation'),
    );
    return _decodeDeleted(res);
  }

  Future<Result<void>> _reorderChildren({
    required String accessToken,
    required String clubId,
    required String table,
    required String parentColumn,
    required String parentId,
    required List<String> orderedIds,
  }) async {
    final tokenError = _validateToken(accessToken);
    if (tokenError != null) return Err<void>(tokenError);
    if (orderedIds.isEmpty) return const Ok<void>(null);
    if (orderedIds.toSet().length != orderedIds.length) {
      return const Err<void>(
        ValidationFailure(
          'Reorder list must not contain duplicate IDs.',
          code: 'DUPLICATE_IDS',
        ),
      );
    }

    final encodedClub = Uri.encodeQueryComponent(clubId);
    final encodedParent = Uri.encodeQueryComponent(parentId);
    for (var i = 0; i < orderedIds.length; i++) {
      final id = orderedIds[i];
      final uri = Uri.parse(
        '${config.restUri}/$table'
        '?id=eq.${Uri.encodeQueryComponent(id)}'
        '&club_id=eq.$encodedClub'
        '&$parentColumn=eq.$encodedParent',
      );
      final res = await _send(
        'PATCH',
        uri,
        _headers(accessToken, prefer: 'return=representation'),
        body: jsonEncode(<String, Object?>{'position': i}),
      );
      final updated = _decodeSingleRow<Map<String, Object?>>(
        res,
        (row) => row,
        emptyAsForbidden: true,
      );
      if (updated case Err<Map<String, Object?>>(:final failure)) {
        return Err<void>(failure);
      }
    }
    return const Ok<void>(null);
  }

  Future<Result<T>> _decodeVersionedRow<T>({
    required Result<HttpResponseData> responseResult,
    required T Function(Map<String, Object?> json) parser,
    required String table,
    required String accessToken,
    required String clubId,
    required String recordId,
    required int expectedVersion,
  }) async {
    final listResult = _decodeRowList(responseResult, parser);
    if (listResult case Err<List<T>>(:final failure)) {
      return Err<T>(failure);
    }
    final rows = (listResult as Ok<List<T>>).value;
    if (rows.isNotEmpty) return Ok<T>(rows.first);

    // Disambiguate stale optimistic version vs. missing/RLS-forbidden row.
    final probeUri = Uri.parse(
      '${config.restUri}/$table'
      '?select=id,version'
      '&id=eq.${Uri.encodeQueryComponent(recordId)}'
      '&club_id=eq.${Uri.encodeQueryComponent(clubId)}',
    );
    final probeRes = await _send('GET', probeUri, _headers(accessToken));
    if (probeRes case Ok<HttpResponseData>(:final value)) {
      if (value.statusCode >= 200 && value.statusCode < 300) {
        try {
          final decoded = jsonDecode(value.body);
          if (decoded is List && decoded.isNotEmpty) {
            final row = decoded.first;
            if (row is Map) {
              final serverVersion = row['version'];
              if (serverVersion != expectedVersion) {
                return Err<T>(
                  ConflictFailure(
                    'Concurrent edit detected on $table ($recordId): expected version $expectedVersion, server is at $serverVersion.',
                    code: 'VERSION_CONFLICT',
                  ),
                );
              }
            }
          }
        } on FormatException {
          // Fall through to NOT_FOUND_OR_FORBIDDEN.
        }
      }
    }

    return const Err<Never>(
      AuthorizationFailure(
        'Target resource not found or mutation denied by club policy.',
        code: 'NOT_FOUND_OR_FORBIDDEN',
      ),
    );
  }

  Map<String, String> _headers(String accessToken, {String? prefer}) =>
      <String, String>{
        'apikey': config.publishableKey,
        'authorization': 'Bearer $accessToken',
        'content-type': 'application/json',
        'accept': 'application/json',
        if (prefer != null) 'prefer': prefer,
      };

  Future<Result<HttpResponseData>> _send(
    String method,
    Uri uri,
    Map<String, String> headers, {
    String? body,
  }) async {
    try {
      final response = await _transport.send(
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
}

Map<String, Object?> _injectCategory(
  Map<String, Object?> row,
  ProgramCategory? category,
) {
  if (category == null || row['category'] != null) return row;
  return <String, Object?>{...row, 'category': category.wireValue};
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
      return Err<List<T>>(
        const ValidationFailure(
          'Expected JSON array from PostgREST.',
          code: 'INVALID_RESPONSE',
        ),
      );
    }
    final items = <T>[];
    for (final raw in decoded) {
      if (raw is! Map) {
        return Err<List<T>>(
          const ValidationFailure(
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
