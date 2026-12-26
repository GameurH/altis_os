import 'package:meta/meta.dart';

import '../domain/enums.dart';
import '../domain/json_validation.dart';

/// Polymorphic prescription contract stored in `block_items.prescription` JSONB.
/// Every variant embeds `schema_v`, enforces strict key allow-lists, and validates
/// bounds at runtime (not debug-only asserts).
@immutable
sealed class Prescription {
  const Prescription({this.schemaVersion = 1});

  final int schemaVersion;
  PrescriptionType get type;

  Map<String, Object?> toJson();

  static Prescription fromJson(
    PrescriptionType type,
    Map<String, Object?> json,
  ) {
    final version = JsonValidation.reqInt(json, 'schema_v');
    if (version != 1) {
      throw FormatException('Unsupported prescription schema_v: $version');
    }
    return switch (type) {
      PrescriptionType.loadReps => LoadRepsPrescription.fromJson(json),
      PrescriptionType.pct1rm => Pct1RmPrescription.fromJson(json),
      PrescriptionType.rpeRir => RpeRirPrescription.fromJson(json),
      PrescriptionType.timeInterval => TimeIntervalPrescription.fromJson(json),
      PrescriptionType.distancePace => DistancePacePrescription.fromJson(json),
      PrescriptionType.holdBreath => HoldBreathPrescription.fromJson(json),
      PrescriptionType.drillQuality => DrillQualityPrescription.fromJson(json),
    };
  }
}

final class LoadRepsPrescription extends Prescription {
  const LoadRepsPrescription({
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    this.targetLoad,
    this.unit = WeightUnit.kg,
    super.schemaVersion,
  }) : assert(sets > 0 && repsMin > 0 && repsMax >= repsMin);

  static const Set<String> allowedKeys = {
    'schema_v',
    'sets',
    'reps_min',
    'reps_max',
    'target_load',
    'unit',
  };

  final int sets;
  final int repsMin;
  final int repsMax;
  final double? targetLoad;
  final WeightUnit unit;

  @override
  PrescriptionType get type => PrescriptionType.loadReps;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'sets': sets,
    'reps_min': repsMin,
    'reps_max': repsMax,
    if (targetLoad != null) 'target_load': targetLoad,
    'unit': unit.wireValue,
  };

  static LoadRepsPrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'LoadRepsPrescription');
    final sets = JsonValidation.reqInt(json, 'sets', min: 1);
    final repsMin = JsonValidation.reqInt(json, 'reps_min', min: 1);
    final repsMax = JsonValidation.reqInt(json, 'reps_max', min: repsMin);
    final targetLoad = JsonValidation.optDouble(
      json,
      'target_load',
      min: 0,
      exclusiveMin: true,
    );
    return LoadRepsPrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      sets: sets,
      repsMin: repsMin,
      repsMax: repsMax,
      targetLoad: targetLoad,
      unit: JsonValidation.parseWeightUnit(json),
    );
  }
}

final class Pct1RmPrescription extends Prescription {
  const Pct1RmPrescription({
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.pct1rm,
    this.targetRpe,
    super.schemaVersion,
  }) : assert(sets > 0 && repsMin > 0 && repsMax >= repsMin && pct1rm > 0);

  static const Set<String> allowedKeys = {
    'schema_v',
    'sets',
    'reps_min',
    'reps_max',
    'pct_1rm',
    'target_rpe',
  };

  final int sets;
  final int repsMin;
  final int repsMax;
  final double pct1rm;
  final double? targetRpe;

  @override
  PrescriptionType get type => PrescriptionType.pct1rm;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'sets': sets,
    'reps_min': repsMin,
    'reps_max': repsMax,
    'pct_1rm': pct1rm,
    if (targetRpe != null) 'target_rpe': targetRpe,
  };

  static Pct1RmPrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'Pct1RmPrescription');
    final sets = JsonValidation.reqInt(json, 'sets', min: 1);
    final repsMin = JsonValidation.reqInt(json, 'reps_min', min: 1);
    final repsMax = JsonValidation.reqInt(json, 'reps_max', min: repsMin);
    return Pct1RmPrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      sets: sets,
      repsMin: repsMin,
      repsMax: repsMax,
      pct1rm: JsonValidation.reqDouble(
        json,
        'pct_1rm',
        min: 0,
        max: 1.25,
        exclusiveMin: true,
      ),
      targetRpe: JsonValidation.optDouble(json, 'target_rpe', min: 1, max: 10),
    );
  }
}

final class RpeRirPrescription extends Prescription {
  const RpeRirPrescription({
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.targetRpe,
    this.targetRir,
    super.schemaVersion,
  }) : assert(sets > 0 && repsMin > 0 && repsMax >= repsMin);

  static const Set<String> allowedKeys = {
    'schema_v',
    'sets',
    'reps_min',
    'reps_max',
    'target_rpe',
    'target_rir',
  };

  final int sets;
  final int repsMin;
  final int repsMax;
  final double targetRpe;
  final int? targetRir;

  @override
  PrescriptionType get type => PrescriptionType.rpeRir;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'sets': sets,
    'reps_min': repsMin,
    'reps_max': repsMax,
    'target_rpe': targetRpe,
    if (targetRir != null) 'target_rir': targetRir,
  };

  static RpeRirPrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(json, allowedKeys, 'RpeRirPrescription');
    final sets = JsonValidation.reqInt(json, 'sets', min: 1);
    final repsMin = JsonValidation.reqInt(json, 'reps_min', min: 1);
    final repsMax = JsonValidation.reqInt(json, 'reps_max', min: repsMin);
    return RpeRirPrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      sets: sets,
      repsMin: repsMin,
      repsMax: repsMax,
      targetRpe: JsonValidation.reqDouble(json, 'target_rpe', min: 1, max: 10),
      targetRir: JsonValidation.optInt(json, 'target_rir', min: 0, max: 10),
    );
  }
}

final class TimeIntervalPrescription extends Prescription {
  const TimeIntervalPrescription({
    required this.rounds,
    required this.workSeconds,
    required this.restSeconds,
    this.targetCalories,
    this.targetWatts,
    super.schemaVersion,
  }) : assert(rounds > 0 && workSeconds > 0 && restSeconds >= 0);

  static const Set<String> allowedKeys = {
    'schema_v',
    'rounds',
    'work_sec',
    'rest_sec',
    'target_calories',
    'target_watts',
  };

  final int rounds;
  final int workSeconds;
  final int restSeconds;
  final int? targetCalories;
  final int? targetWatts;

  @override
  PrescriptionType get type => PrescriptionType.timeInterval;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'rounds': rounds,
    'work_sec': workSeconds,
    'rest_sec': restSeconds,
    if (targetCalories != null) 'target_calories': targetCalories,
    if (targetWatts != null) 'target_watts': targetWatts,
  };

  static TimeIntervalPrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(
      json,
      allowedKeys,
      'TimeIntervalPrescription',
    );
    return TimeIntervalPrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      rounds: JsonValidation.reqInt(json, 'rounds', min: 1),
      workSeconds: JsonValidation.reqInt(json, 'work_sec', min: 1),
      restSeconds: JsonValidation.reqInt(json, 'rest_sec', min: 0),
      targetCalories: JsonValidation.optInt(json, 'target_calories', min: 1),
      targetWatts: JsonValidation.optInt(json, 'target_watts', min: 1),
    );
  }
}

final class DistancePacePrescription extends Prescription {
  const DistancePacePrescription({
    required this.intervals,
    required this.distanceMeters,
    this.targetPaceSecPer500m,
    super.schemaVersion,
  }) : assert(intervals > 0 && distanceMeters > 0);

  static const Set<String> allowedKeys = {
    'schema_v',
    'intervals',
    'distance_m',
    'target_pace_sec_500m',
  };

  final int intervals;
  final double distanceMeters;
  final double? targetPaceSecPer500m;

  @override
  PrescriptionType get type => PrescriptionType.distancePace;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'intervals': intervals,
    'distance_m': distanceMeters,
    if (targetPaceSecPer500m != null)
      'target_pace_sec_500m': targetPaceSecPer500m,
  };

  static DistancePacePrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(
      json,
      allowedKeys,
      'DistancePacePrescription',
    );
    return DistancePacePrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      intervals: JsonValidation.reqInt(json, 'intervals', min: 1),
      distanceMeters: JsonValidation.reqDouble(
        json,
        'distance_m',
        min: 0,
        exclusiveMin: true,
      ),
      targetPaceSecPer500m: JsonValidation.optDouble(
        json,
        'target_pace_sec_500m',
        min: 0,
        exclusiveMin: true,
      ),
    );
  }
}

final class HoldBreathPrescription extends Prescription {
  const HoldBreathPrescription({
    required this.sets,
    required this.holdSeconds,
    this.unilateral = false,
    this.breathCadence,
    super.schemaVersion,
  }) : assert(sets > 0 && holdSeconds > 0);

  static const Set<String> allowedKeys = {
    'schema_v',
    'sets',
    'hold_sec',
    'unilateral',
    'breath_cadence',
  };

  final int sets;
  final int holdSeconds;
  final bool unilateral;
  final String? breathCadence;

  @override
  PrescriptionType get type => PrescriptionType.holdBreath;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'sets': sets,
    'hold_sec': holdSeconds,
    'unilateral': unilateral,
    if (breathCadence != null) 'breath_cadence': breathCadence,
  };

  static HoldBreathPrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(
      json,
      allowedKeys,
      'HoldBreathPrescription',
    );
    return HoldBreathPrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      sets: JsonValidation.reqInt(json, 'sets', min: 1),
      holdSeconds: JsonValidation.reqInt(json, 'hold_sec', min: 1),
      unilateral: JsonValidation.optBool(json, 'unilateral'),
      breathCadence: JsonValidation.optStr(
        json,
        'breath_cadence',
        allowEmpty: false,
      ),
    );
  }
}

final class DrillQualityPrescription extends Prescription {
  const DrillQualityPrescription({
    required this.sets,
    required this.attemptsPerSet,
    required this.focusCue,
    super.schemaVersion,
  }) : assert(sets > 0 && attemptsPerSet > 0);

  static const Set<String> allowedKeys = {
    'schema_v',
    'sets',
    'attempts_per_set',
    'focus_cue',
  };

  final int sets;
  final int attemptsPerSet;
  final String focusCue;

  @override
  PrescriptionType get type => PrescriptionType.drillQuality;

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'sets': sets,
    'attempts_per_set': attemptsPerSet,
    'focus_cue': focusCue,
  };

  static DrillQualityPrescription fromJson(Map<String, Object?> json) {
    JsonValidation.rejectUnknownKeys(
      json,
      allowedKeys,
      'DrillQualityPrescription',
    );
    return DrillQualityPrescription(
      schemaVersion: JsonValidation.reqInt(json, 'schema_v', min: 1, max: 1),
      sets: JsonValidation.reqInt(json, 'sets', min: 1),
      attemptsPerSet: JsonValidation.reqInt(json, 'attempts_per_set', min: 1),
      focusCue: JsonValidation.optStr(json, 'focus_cue') ?? '',
    );
  }
}
