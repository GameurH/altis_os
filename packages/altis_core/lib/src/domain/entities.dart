import 'package:meta/meta.dart';

import '../engine/metric_result.dart';
import '../engine/prescription.dart';
import '../engine/scaling_resolver.dart';
import '../engine/timer_config.dart';
import 'enums.dart';
import 'json_validation.dart';

/// Tier-specific override entry inside `block_items.scaling_variants`.
/// Requires `schema_v == 1` and forbids reserved metadata keys inside [prescriptionPatch].
@immutable
final class TierScalingOverride {
  const TierScalingOverride({
    this.schemaVersion = 1,
    this.prescriptionType,
    this.exerciseId,
    this.restSeconds,
    this.tempo,
    this.prescriptionPatch = const <String, Object?>{},
  });

  static const Set<String> reservedKeys = {
    'schema_v',
    'prescription_type',
    'exercise_id',
    'rest_seconds',
    'tempo',
  };

  final int schemaVersion;
  final PrescriptionType? prescriptionType;
  final String? exerciseId;
  final int? restSeconds;
  final String? tempo;
  final Map<String, Object?> prescriptionPatch;

  Map<String, Object?> toJson() {
    for (final key in prescriptionPatch.keys) {
      if (reservedKeys.contains(key)) {
        throw FormatException(
          'Reserved key "$key" must not appear inside prescriptionPatch',
        );
      }
    }
    return {
      'schema_v': schemaVersion,
      ...prescriptionPatch,
      if (prescriptionType != null)
        'prescription_type': prescriptionType!.wireValue,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (restSeconds != null) 'rest_seconds': restSeconds,
      if (tempo != null) 'tempo': tempo,
    };
  }

  static TierScalingOverride fromJson(Map<String, Object?> json) {
    final version = JsonValidation.reqInt(json, 'schema_v');
    if (version != 1) {
      throw FormatException('Unsupported scaling_variants schema_v: $version');
    }

    final rawType = JsonValidation.optStr(
      json,
      'prescription_type',
      allowEmpty: false,
    );
    final exerciseId = JsonValidation.optStr(
      json,
      'exercise_id',
      allowEmpty: false,
    );
    final restSeconds = JsonValidation.optInt(json, 'rest_seconds', min: 0);
    final tempo = JsonValidation.optStr(json, 'tempo', allowEmpty: false);

    final patch = <String, Object?>{};
    for (final entry in json.entries) {
      if (!reservedKeys.contains(entry.key)) {
        patch[entry.key] = entry.value;
      }
    }

    return TierScalingOverride(
      schemaVersion: version,
      prescriptionType: rawType == null
          ? null
          : PrescriptionType.fromWire(rawType),
      exerciseId: exerciseId,
      restSeconds: restSeconds,
      tempo: tempo,
      prescriptionPatch: Map<String, Object?>.unmodifiable(patch),
    );
  }
}

/// Canonical `block_items` entity mirroring Postgres schema.
@immutable
final class BlockItem {
  const BlockItem({
    required this.id,
    required this.clubId,
    required this.workoutBlockId,
    required this.exerciseId,
    required this.position,
    required this.prescription,
    this.scalingVariants = const <ScalingTier, TierScalingOverride>{},
    this.restSeconds,
    this.tempo,
  }) : assert(position >= 0);

  final String id;
  final String clubId;
  final String workoutBlockId;
  final String exerciseId;
  final int position;
  final Prescription prescription;
  final Map<ScalingTier, TierScalingOverride> scalingVariants;
  final int? restSeconds;
  final String? tempo;

  PrescriptionType get prescriptionType => prescription.type;

  /// Exact Postgres `public.block_items` column payload.
  Map<String, Object?> toRowJson() => {
    'id': id,
    'club_id': clubId,
    'workout_block_id': workoutBlockId,
    'exercise_id': exerciseId,
    'position': position,
    'prescription_type': prescriptionType.wireValue,
    'prescription': prescription.toJson(),
    'scaling_variants': {
      for (final entry in scalingVariants.entries)
        entry.key.wireValue: entry.value.toJson(),
    },
    if (restSeconds != null) 'rest_seconds': restSeconds,
    if (tempo != null) 'tempo': tempo,
  };

  Map<String, Object?> toJson() => toRowJson();

  static BlockItem fromJson(Map<String, Object?> json) {
    final type = PrescriptionType.fromWire(
      JsonValidation.reqStr(json, 'prescription_type'),
    );
    final prescription = Prescription.fromJson(
      type,
      JsonValidation.reqMap(json, 'prescription'),
    );

    final rawVariants =
        JsonValidation.optMap(json, 'scaling_variants') ??
        const <String, Object?>{};
    final variants = <ScalingTier, TierScalingOverride>{};
    for (final entry in rawVariants.entries) {
      final tier = ScalingTier.fromWire(entry.key);
      if (entry.value is! Map<String, Object?>) {
        throw FormatException(
          'Invalid scaling_variants payload for tier "${entry.key}"',
        );
      }
      final parsedOverride = TierScalingOverride.fromJson(
        entry.value! as Map<String, Object?>,
      );
      // Validate tier override eagerly at parse time so corrupt variants never reach the gym floor.
      ScalingResolver.resolvePrescription(
        base: prescription,
        override: parsedOverride,
      );
      variants[tier] = parsedOverride;
    }

    return BlockItem(
      id: JsonValidation.reqStr(json, 'id'),
      clubId: JsonValidation.reqStr(json, 'club_id'),
      workoutBlockId: JsonValidation.reqStr(json, 'workout_block_id'),
      exerciseId: JsonValidation.reqStr(json, 'exercise_id'),
      position: JsonValidation.reqInt(json, 'position', min: 0),
      prescription: prescription,
      scalingVariants: Map<ScalingTier, TierScalingOverride>.unmodifiable(
        variants,
      ),
      restSeconds: JsonValidation.optInt(json, 'rest_seconds', min: 0),
      tempo: JsonValidation.optStr(json, 'tempo', allowEmpty: false),
    );
  }
}

/// Optional tier override attached to `workout_blocks.scaling_overrides`.
@immutable
final class BlockScalingOverride {
  const BlockScalingOverride({
    this.schemaVersion = 1,
    this.timerConfig,
    this.notes,
  });

  static const Set<String> allowedKeys = {'schema_v', 'timer_config', 'notes'};

  final int schemaVersion;
  final BlockTimerConfig? timerConfig;
  final String? notes;

  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    if (timerConfig != null) 'timer_config': timerConfig!.toJson(),
    if (notes != null) 'notes': notes,
  };

  static BlockScalingOverride fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'BlockScalingOverride');
    final version = JsonValidation.reqInt(json, 'schema_v');
    if (version != 1) {
      throw FormatException('Unsupported scaling_overrides schema_v: $version');
    }
    final rawTimer = JsonValidation.optMap(json, 'timer_config');
    return BlockScalingOverride(
      schemaVersion: version,
      timerConfig: rawTimer == null
          ? null
          : BlockTimerConfig.fromJson(rawTimer),
      notes: JsonValidation.optStr(json, 'notes'),
    );
  }
}

/// Canonical `workout_blocks` entity mirroring Postgres schema.
@immutable
final class WorkoutBlock {
  const WorkoutBlock({
    required this.id,
    required this.clubId,
    required this.workoutTemplateId,
    required this.position,
    required this.blockType,
    required this.title,
    this.timerConfig,
    this.scalingOverrides = const <ScalingTier, BlockScalingOverride>{},
    this.notes = '',
    this.items = const <BlockItem>[],
  }) : assert(position >= 0);

  final String id;
  final String clubId;
  final String workoutTemplateId;
  final int position;
  final BlockType blockType;
  final String title;
  final BlockTimerConfig? timerConfig;
  final Map<ScalingTier, BlockScalingOverride> scalingOverrides;
  final String notes;
  final List<BlockItem> items;

  /// Exact Postgres `public.workout_blocks` column payload (safe for PostgREST insert/upsert).
  Map<String, Object?> toRowJson() => {
    'id': id,
    'club_id': clubId,
    'workout_template_id': workoutTemplateId,
    'position': position,
    'block_type': blockType.wireValue,
    'title': title,
    if (timerConfig != null) 'timer_config': timerConfig!.toJson(),
    'scaling_overrides': {
      for (final entry in scalingOverrides.entries)
        entry.key.wireValue: entry.value.toJson(),
    },
    'notes': notes,
  };

  /// Hydrated aggregate JSON including nested child items.
  Map<String, Object?> toJson() => {
    ...toRowJson(),
    'items': items.map((e) => e.toJson()).toList(growable: false),
  };

  static WorkoutBlock fromJson(Map<String, Object?> json) {
    final rawTimer = JsonValidation.optMap(json, 'timer_config');
    final rawOverrides =
        JsonValidation.optMap(json, 'scaling_overrides') ??
        const <String, Object?>{};
    final overrides = <ScalingTier, BlockScalingOverride>{};
    for (final entry in rawOverrides.entries) {
      final tier = ScalingTier.fromWire(entry.key);
      if (entry.value is! Map<String, Object?>) {
        throw FormatException(
          'Invalid block scaling_overrides payload for tier "${entry.key}"',
        );
      }
      overrides[tier] = BlockScalingOverride.fromJson(
        entry.value! as Map<String, Object?>,
      );
    }

    // Accept both hydrated `items` and default PostgREST relational `block_items`
    final rawItems =
        JsonValidation.optList(json, 'items') ??
        JsonValidation.optList(json, 'block_items') ??
        const <Object?>[];
    final parsedItems =
        rawItems
            .map((e) {
              if (e is! Map<String, Object?>) {
                throw const FormatException('Invalid block item entry');
              }
              return BlockItem.fromJson(e);
            })
            .toList(growable: false)
          ..sort((a, b) => a.position.compareTo(b.position));

    return WorkoutBlock(
      id: JsonValidation.reqStr(json, 'id'),
      clubId: JsonValidation.reqStr(json, 'club_id'),
      workoutTemplateId: JsonValidation.reqStr(json, 'workout_template_id'),
      position: JsonValidation.reqInt(json, 'position', min: 0),
      blockType: BlockType.fromWire(JsonValidation.reqStr(json, 'block_type')),
      title: JsonValidation.reqStr(json, 'title'),
      timerConfig: rawTimer == null
          ? null
          : BlockTimerConfig.fromJson(rawTimer),
      scalingOverrides: Map<ScalingTier, BlockScalingOverride>.unmodifiable(
        overrides,
      ),
      notes: JsonValidation.optStr(json, 'notes') ?? '',
      items: List<BlockItem>.unmodifiable(parsedItems),
    );
  }
}

/// Canonical `workout_templates` entity carrying ordered polymorphic blocks.
/// [category] is optional because `public.workout_templates` inherits category from `public.programs`.
@immutable
final class WorkoutTemplate {
  const WorkoutTemplate({
    required this.id,
    required this.clubId,
    required this.programWeekId,
    required this.dayOfWeek,
    required this.title,
    this.category,
    this.estimatedMinutes = 60,
    this.coachBrief = '',
    this.version = 1,
    this.blocks = const <WorkoutBlock>[],
  }) : assert(dayOfWeek >= 1 && dayOfWeek <= 7 && estimatedMinutes > 0);

  final String id;
  final String clubId;
  final String programWeekId;
  final int dayOfWeek;
  final String title;
  final ProgramCategory? category;
  final int estimatedMinutes;
  final String coachBrief;
  final int version;
  final List<WorkoutBlock> blocks;

  /// Enforces non-medical boundary banner whenever template belongs to `mobility_recovery`,
  /// contains a `mobility_flow` block, or prescribes any `hold_breath` recovery item.
  bool get requiresNonMedicalBoundary =>
      (category?.requiresNonMedicalBoundary ?? false) ||
      blocks.any(
        (b) =>
            b.blockType == BlockType.mobilityFlow ||
            b.items.any(
              (i) =>
                  i.prescriptionType == PrescriptionType.holdBreath ||
                  i.scalingVariants.values.any(
                    (v) => v.prescriptionType == PrescriptionType.holdBreath,
                  ),
            ),
      );

  /// Exact Postgres `public.workout_templates` column payload (safe for PostgREST insert/upsert).
  Map<String, Object?> toRowJson() => {
    'id': id,
    'club_id': clubId,
    'program_week_id': programWeekId,
    'day_of_week': dayOfWeek,
    'title': title,
    'estimated_minutes': estimatedMinutes,
    'coach_brief': coachBrief,
    'version': version,
  };

  /// Hydrated aggregate JSON including optional program category and nested blocks.
  Map<String, Object?> toJson() => {
    ...toRowJson(),
    if (category != null) 'category': category!.wireValue,
    'blocks': blocks.map((e) => e.toJson()).toList(growable: false),
  };

  static WorkoutTemplate fromJson(Map<String, Object?> json) {
    final rawCategory = JsonValidation.optStr(
      json,
      'category',
      allowEmpty: false,
    );
    // Accept both hydrated `blocks` and default PostgREST relational `workout_blocks`
    final rawBlocks =
        JsonValidation.optList(json, 'blocks') ??
        JsonValidation.optList(json, 'workout_blocks') ??
        const <Object?>[];
    final parsedBlocks =
        rawBlocks
            .map((e) {
              if (e is! Map<String, Object?>) {
                throw const FormatException('Invalid workout block entry');
              }
              return WorkoutBlock.fromJson(e);
            })
            .toList(growable: false)
          ..sort((a, b) => a.position.compareTo(b.position));

    return WorkoutTemplate(
      id: JsonValidation.reqStr(json, 'id'),
      clubId: JsonValidation.reqStr(json, 'club_id'),
      programWeekId: JsonValidation.reqStr(json, 'program_week_id'),
      dayOfWeek: JsonValidation.reqInt(json, 'day_of_week', min: 1, max: 7),
      title: JsonValidation.reqStr(json, 'title'),
      category: rawCategory == null
          ? null
          : ProgramCategory.fromWire(rawCategory),
      estimatedMinutes:
          JsonValidation.optInt(json, 'estimated_minutes', min: 1) ?? 60,
      coachBrief: JsonValidation.optStr(json, 'coach_brief') ?? '',
      version: JsonValidation.optInt(json, 'version', min: 1) ?? 1,
      blocks: List<WorkoutBlock>.unmodifiable(parsedBlocks),
    );
  }
}

/// Canonical `athlete_benchmarks` entity powering `%1RM` and pace scaling.
@immutable
final class AthleteBenchmark {
  const AthleteBenchmark({
    required this.id,
    required this.clubId,
    required this.athleteId,
    required this.exerciseId,
    required this.metricKey,
    required this.value,
    required this.unit,
    required this.measuredAt,
    this.sourceSessionId,
  }) : assert(value > 0);

  final String id;
  final String clubId;
  final String athleteId;
  final String exerciseId;
  final String metricKey;
  final double value;
  final String unit;
  final DateTime measuredAt;
  final String? sourceSessionId;

  Map<String, Object?> toJson() => {
    'id': id,
    'club_id': clubId,
    'athlete_id': athleteId,
    'exercise_id': exerciseId,
    'metric_key': metricKey,
    'value': value,
    'unit': unit,
    'measured_at': measuredAt.toUtc().toIso8601String(),
    if (sourceSessionId != null) 'source_session_id': sourceSessionId,
  };

  static AthleteBenchmark fromJson(
    Map<String, Object?> json,
  ) => AthleteBenchmark(
    id: JsonValidation.reqStr(json, 'id'),
    clubId: JsonValidation.reqStr(json, 'club_id'),
    athleteId: JsonValidation.reqStr(json, 'athlete_id'),
    exerciseId: JsonValidation.reqStr(json, 'exercise_id'),
    metricKey: JsonValidation.reqStr(json, 'metric_key'),
    // Postgres `numeric(10,3)` may arrive as either num or decimal string via PostgREST
    value: JsonValidation.reqDouble(
      json,
      'value',
      allowNumericString: true,
      min: 0,
      exclusiveMin: true,
    ),
    unit: JsonValidation.reqStr(json, 'unit'),
    measuredAt: JsonValidation.reqDateTime(json, 'measured_at'),
    sourceSessionId: JsonValidation.optStr(
      json,
      'source_session_id',
      allowEmpty: false,
    ),
  );
}

/// Canonical `workout_sessions` execution entity mirroring offline Drift & Supabase tables.
@immutable
final class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.clubId,
    required this.groupId,
    required this.athleteId,
    required this.scheduledFor,
    required this.startedAt,
    required this.clientUpdatedAt,
    this.workoutTemplateId,
    this.selectedTier = ScalingTier.performance,
    this.completedAt,
    this.status = SessionStatus.inProgress,
    this.readinessScore,
    this.sorenessScore,
    this.sessionRpe,
    this.athleteNotes = '',
  });

  final String id;
  final String clubId;
  final String groupId;
  final String athleteId;
  final String? workoutTemplateId;
  final String scheduledFor;
  final ScalingTier selectedTier;
  final DateTime startedAt;
  final DateTime? completedAt;
  final SessionStatus status;
  final int? readinessScore;
  final int? sorenessScore;
  final int? sessionRpe;
  final String athleteNotes;
  final DateTime clientUpdatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'club_id': clubId,
    'group_id': groupId,
    'athlete_id': athleteId,
    if (workoutTemplateId != null) 'workout_template_id': workoutTemplateId,
    'scheduled_for': scheduledFor,
    'selected_tier': selectedTier.wireValue,
    'started_at': startedAt.toUtc().toIso8601String(),
    if (completedAt != null)
      'completed_at': completedAt!.toUtc().toIso8601String(),
    'status': status.wireValue,
    if (readinessScore != null) 'readiness_score': readinessScore,
    if (sorenessScore != null) 'soreness_score': sorenessScore,
    if (sessionRpe != null) 'session_rpe': sessionRpe,
    'athlete_notes': athleteNotes,
    'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
  };

  static WorkoutSession fromJson(Map<String, Object?> json) {
    final rawTier = JsonValidation.optStr(
      json,
      'selected_tier',
      allowEmpty: false,
    );
    final rawStatus = JsonValidation.optStr(json, 'status', allowEmpty: false);
    return WorkoutSession(
      id: JsonValidation.reqStr(json, 'id'),
      clubId: JsonValidation.reqStr(json, 'club_id'),
      groupId: JsonValidation.reqStr(json, 'group_id'),
      athleteId: JsonValidation.reqStr(json, 'athlete_id'),
      workoutTemplateId: JsonValidation.optStr(
        json,
        'workout_template_id',
        allowEmpty: false,
      ),
      scheduledFor: JsonValidation.reqIsoDate(json, 'scheduled_for'),
      selectedTier: rawTier == null
          ? ScalingTier.performance
          : ScalingTier.fromWire(rawTier),
      startedAt: JsonValidation.reqDateTime(json, 'started_at'),
      completedAt: JsonValidation.optDateTime(json, 'completed_at'),
      status: rawStatus == null
          ? SessionStatus.inProgress
          : SessionStatus.fromWire(rawStatus),
      readinessScore: JsonValidation.optInt(
        json,
        'readiness_score',
        min: 1,
        max: 5,
      ),
      sorenessScore: JsonValidation.optInt(
        json,
        'soreness_score',
        min: 1,
        max: 5,
      ),
      sessionRpe: JsonValidation.optInt(json, 'session_rpe', min: 1, max: 10),
      athleteNotes: JsonValidation.optStr(json, 'athlete_notes') ?? '',
      clientUpdatedAt: JsonValidation.reqDateTime(json, 'client_updated_at'),
    );
  }
}

/// Canonical `set_logs` atomic execution log entity.
@immutable
final class SetLog {
  const SetLog({
    required this.id,
    required this.clubId,
    required this.workoutSessionId,
    required this.exerciseId,
    required this.setIndex,
    required this.result,
    required this.idempotencyKey,
    required this.completedAt,
    required this.clientUpdatedAt,
    this.workoutBlockId,
    this.blockItemId,
    this.isPr = false,
    this.deletedAt,
  }) : assert(setIndex >= 1);

  final String id;
  final String clubId;
  final String workoutSessionId;
  final String? workoutBlockId;
  final String? blockItemId;
  final String exerciseId;
  final int setIndex;
  final MetricResult result;
  final bool isPr;
  final String idempotencyKey;
  final DateTime completedAt;
  final DateTime clientUpdatedAt;
  final DateTime? deletedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'club_id': clubId,
    'workout_session_id': workoutSessionId,
    if (workoutBlockId != null) 'workout_block_id': workoutBlockId,
    if (blockItemId != null) 'block_item_id': blockItemId,
    'exercise_id': exerciseId,
    'set_index': setIndex,
    'result_type': result.resultType,
    'metrics': result.toJson(),
    'is_pr': isPr,
    'idempotency_key': idempotencyKey,
    'completed_at': completedAt.toUtc().toIso8601String(),
    'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
    if (deletedAt != null) 'deleted_at': deletedAt!.toUtc().toIso8601String(),
  };

  static SetLog fromJson(Map<String, Object?> json) => SetLog(
    id: JsonValidation.reqStr(json, 'id'),
    clubId: JsonValidation.reqStr(json, 'club_id'),
    workoutSessionId: JsonValidation.reqStr(json, 'workout_session_id'),
    workoutBlockId: JsonValidation.optStr(
      json,
      'workout_block_id',
      allowEmpty: false,
    ),
    blockItemId: JsonValidation.optStr(
      json,
      'block_item_id',
      allowEmpty: false,
    ),
    exerciseId: JsonValidation.reqStr(json, 'exercise_id'),
    setIndex: JsonValidation.reqInt(json, 'set_index', min: 1),
    result: MetricResult.fromJson(
      JsonValidation.reqStr(json, 'result_type'),
      JsonValidation.reqMap(json, 'metrics'),
    ),
    isPr: JsonValidation.optBool(json, 'is_pr'),
    idempotencyKey: JsonValidation.reqStr(json, 'idempotency_key'),
    completedAt: JsonValidation.reqDateTime(json, 'completed_at'),
    clientUpdatedAt: JsonValidation.reqDateTime(json, 'client_updated_at'),
    deletedAt: JsonValidation.optDateTime(json, 'deleted_at'),
  );
}
