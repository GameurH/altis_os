import 'package:meta/meta.dart';

import '../domain/enums.dart';

/// Polymorphic logged set/round/drill/hold result stored in `set_logs.metrics` JSONB.
@immutable
sealed class MetricResult {
  const MetricResult({this.schemaVersion = 1});

  final int schemaVersion;
  String get resultType;

  Map<String, Object?> toJson();

  static MetricResult fromJson(String resultType, Map<String, Object?> json) {
    final version = (json['schema_v'] as num?)?.toInt();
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

  static StrengthSetResult fromJson(Map<String, Object?> json) =>
      StrengthSetResult(
        schemaVersion: (json['schema_v'] as num).toInt(),
        reps: (json['reps'] as num).toInt(),
        load: (json['load'] as num).toDouble(),
        unit: json['unit'] == 'lb' ? WeightUnit.lb : WeightUnit.kg,
        rpe: (json['rpe'] as num?)?.toDouble(),
      );
}

final class ConditioningRoundResult extends MetricResult {
  const ConditioningRoundResult({
    required this.elapsedSeconds,
    this.repsCompleted,
    this.calories,
    this.avgWatts,
    super.schemaVersion,
  });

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

  static ConditioningRoundResult fromJson(Map<String, Object?> json) =>
      ConditioningRoundResult(
        schemaVersion: (json['schema_v'] as num).toInt(),
        elapsedSeconds: (json['elapsed_sec'] as num).toInt(),
        repsCompleted: (json['reps'] as num?)?.toInt(),
        calories: (json['calories'] as num?)?.toInt(),
        avgWatts: (json['avg_watts'] as num?)?.toInt(),
      );
}

final class DistanceSplitResult extends MetricResult {
  const DistanceSplitResult({
    required this.distanceMeters,
    required this.elapsedSeconds,
    super.schemaVersion,
  });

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

  static DistanceSplitResult fromJson(Map<String, Object?> json) =>
      DistanceSplitResult(
        schemaVersion: (json['schema_v'] as num).toInt(),
        distanceMeters: (json['distance_m'] as num).toDouble(),
        elapsedSeconds: (json['elapsed_sec'] as num).toDouble(),
      );
}

final class SkillDrillResult extends MetricResult {
  const SkillDrillResult({
    required this.attempts,
    required this.qualityRating,
    this.peakVelocityMs,
    super.schemaVersion,
  }) : assert(qualityRating >= 1 && qualityRating <= 5);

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

  static SkillDrillResult fromJson(Map<String, Object?> json) =>
      SkillDrillResult(
        schemaVersion: (json['schema_v'] as num).toInt(),
        attempts: (json['attempts'] as num).toInt(),
        qualityRating: (json['quality_rating'] as num).toInt(),
        peakVelocityMs: (json['peak_velocity_ms'] as num?)?.toDouble(),
      );
}

final class MobilityHoldResult extends MetricResult {
  const MobilityHoldResult({
    required this.holdSeconds,
    required this.completedBothSides,
    this.discomfortFlag = false,
    super.schemaVersion,
  });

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

  static MobilityHoldResult fromJson(Map<String, Object?> json) =>
      MobilityHoldResult(
        schemaVersion: (json['schema_v'] as num).toInt(),
        holdSeconds: (json['hold_sec'] as num).toInt(),
        completedBothSides: json['completed_both_sides'] == true,
        discomfortFlag: json['discomfort_flag'] == true,
      );
}
