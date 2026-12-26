import 'package:meta/meta.dart';

import '../domain/enums.dart';
import '../domain/json_validation.dart';

/// Polymorphic logged set/round/drill/hold result stored in `set_logs.metrics` JSONB.
@immutable
sealed class MetricResult {
  const MetricResult({this.schemaVersion = 1});

  final int schemaVersion;
  String get resultType;

  Map<String, Object?> toJson();

  static MetricResult fromJson(String resultType, Map<String, Object?> json) {
    final version = JsonValidation.reqInt(json, 'schema_v');
    if (version != 1) {
      throw FormatException('Unsupported metric schema_v: $version');
    }
    return switch (resultType) {
      'strength_set' => StrengthSetResult.fromJson(json),
      'conditioning_round' => ConditioningRoundResult.fromJson(json),
      'distance_split' => DistanceSplitResult.fromJson(json),
      'skill_drill' => SkillDrillResult.fromJson(json),
      'mobility_hold' => MobilityHoldResult.fromJson(json),
      _ => throw FormatException('Unknown resultType: $resultType'),
    };
  }
}

final class StrengthSetResult extends MetricResult {
  const StrengthSetResult({
    required this.reps,
    required this.load,
    this.unit = WeightUnit.kg,
    this.rpe,
    super.schemaVersion,
  });

  static const Set<String> allowedKeys = {
    'schema_v',
    'reps',
    'load',
    'unit',
    'rpe',
  };

  final int reps;
  final double load;
  final WeightUnit unit;
  final double? rpe;

  @override
  String get resultType => 'strength_set';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'reps': reps,
    'load': load,
    'unit': unit.wireValue,
    if (rpe != null) 'rpe': rpe,
  };

  static StrengthSetResult fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'StrengthSetResult');
    return StrengthSetResult(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      reps: JsonValidation.reqInt(json, 'reps', min: 0),
      load: JsonValidation.reqDouble(json, 'load', min: 0),
      unit: JsonValidation.parseWeightUnit(json),
      rpe: JsonValidation.optDouble(json, 'rpe', min: 1, max: 10),
    );
  }
}

final class ConditioningRoundResult extends MetricResult {
  const ConditioningRoundResult({
    required this.elapsedSeconds,
    this.repsCompleted,
    this.calories,
    this.avgWatts,
    super.schemaVersion,
  });

  static const Set<String> allowedKeys = {
    'schema_v',
    'elapsed_sec',
    'reps',
    'calories',
    'avg_watts',
  };

  final int elapsedSeconds;
  final int? repsCompleted;
  final int? calories;
  final int? avgWatts;

  @override
  String get resultType => 'conditioning_round';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'elapsed_sec': elapsedSeconds,
    if (repsCompleted != null) 'reps': repsCompleted,
    if (calories != null) 'calories': calories,
    if (avgWatts != null) 'avg_watts': avgWatts,
  };

  static ConditioningRoundResult fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(
      json,
      allowedKeys,
      'ConditioningRoundResult',
    );
    return ConditioningRoundResult(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      elapsedSeconds: JsonValidation.reqInt(json, 'elapsed_sec', min: 0),
      repsCompleted: JsonValidation.optInt(json, 'reps', min: 0),
      calories: JsonValidation.optInt(json, 'calories', min: 0),
      avgWatts: JsonValidation.optInt(json, 'avg_watts', min: 0),
    );
  }
}

final class DistanceSplitResult extends MetricResult {
  const DistanceSplitResult({
    required this.distanceMeters,
    required this.elapsedSeconds,
    super.schemaVersion,
  });

  static const Set<String> allowedKeys = {
    'schema_v',
    'distance_m',
    'elapsed_sec',
  };

  final double distanceMeters;
  final double elapsedSeconds;

  @override
  String get resultType => 'distance_split';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'distance_m': distanceMeters,
    'elapsed_sec': elapsedSeconds,
  };

  static DistanceSplitResult fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'DistanceSplitResult');
    return DistanceSplitResult(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      distanceMeters: JsonValidation.reqDouble(
        json,
        'distance_m',
        min: 0,
        exclusiveMin: true,
      ),
      elapsedSeconds: JsonValidation.reqDouble(
        json,
        'elapsed_sec',
        min: 0,
        exclusiveMin: true,
      ),
    );
  }
}

final class SkillDrillResult extends MetricResult {
  const SkillDrillResult({
    required this.attempts,
    required this.qualityRating,
    this.peakVelocityMs,
    super.schemaVersion,
  }) : assert(qualityRating >= 1 && qualityRating <= 5);

  static const Set<String> allowedKeys = {
    'schema_v',
    'attempts',
    'quality_rating',
    'peak_velocity_ms',
  };

  final int attempts;
  final int qualityRating;
  final double? peakVelocityMs;

  @override
  String get resultType => 'skill_drill';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'attempts': attempts,
    'quality_rating': qualityRating,
    if (peakVelocityMs != null) 'peak_velocity_ms': peakVelocityMs,
  };

  static SkillDrillResult fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'SkillDrillResult');
    return SkillDrillResult(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      attempts: JsonValidation.reqInt(json, 'attempts', min: 1),
      qualityRating: JsonValidation.reqInt(
        json,
        'quality_rating',
        min: 1,
        max: 5,
      ),
      peakVelocityMs: JsonValidation.optDouble(
        json,
        'peak_velocity_ms',
        min: 0,
        exclusiveMin: true,
      ),
    );
  }
}

final class MobilityHoldResult extends MetricResult {
  const MobilityHoldResult({
    required this.holdSeconds,
    required this.completedBothSides,
    this.discomfortFlag = false,
    super.schemaVersion,
  });

  static const Set<String> allowedKeys = {
    'schema_v',
    'hold_sec',
    'completed_both_sides',
    'discomfort_flag',
  };

  final int holdSeconds;
  final bool completedBothSides;

  /// Non-medical coaching signal alerting coach to scale or recommend clinical care.
  final bool discomfortFlag;

  @override
  String get resultType => 'mobility_hold';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'hold_sec': holdSeconds,
    'completed_both_sides': completedBothSides,
    'discomfort_flag': discomfortFlag,
  };

  static MobilityHoldResult fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'MobilityHoldResult');
    return MobilityHoldResult(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      holdSeconds: JsonValidation.reqInt(json, 'hold_sec', min: 0),
      completedBothSides: JsonValidation.reqBool(json, 'completed_both_sides'),
      discomfortFlag: JsonValidation.optBool(json, 'discomfort_flag'),
    );
  }
}
