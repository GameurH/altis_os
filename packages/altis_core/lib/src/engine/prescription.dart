import 'package:meta/meta.dart';

import '../domain/enums.dart';

/// Polymorphic prescription contract stored in `block_items.prescription` JSONB.
/// Every variant embeds `schema_v` for forward-compatible schema evolution.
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
    final version = _requireInt(json, 'schema_v');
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

  static LoadRepsPrescription fromJson(Map<String, Object?> json) =>
      LoadRepsPrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        sets: _requireInt(json, 'sets'),
        repsMin: _requireInt(json, 'reps_min'),
        repsMax: _requireInt(json, 'reps_max'),
        targetLoad: _optionalDouble(json, 'target_load'),
        unit: json['unit'] == 'lb' ? WeightUnit.lb : WeightUnit.kg,
      );
}

final class Pct1RmPrescription extends Prescription {
  const Pct1RmPrescription({
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.pct1rm,
    this.targetRpe,
    super.schemaVersion,
  }) : assert(pct1rm > 0 && pct1rm <= 1.25);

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

  static Pct1RmPrescription fromJson(Map<String, Object?> json) =>
      Pct1RmPrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        sets: _requireInt(json, 'sets'),
        repsMin: _requireInt(json, 'reps_min'),
        repsMax: _requireInt(json, 'reps_max'),
        pct1rm: _requireDouble(json, 'pct_1rm'),
        targetRpe: _optionalDouble(json, 'target_rpe'),
      );
}

final class RpeRirPrescription extends Prescription {
  const RpeRirPrescription({
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.targetRpe,
    this.targetRir,
    super.schemaVersion,
  }) : assert(targetRpe >= 1.0 && targetRpe <= 10.0);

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

  static RpeRirPrescription fromJson(Map<String, Object?> json) =>
      RpeRirPrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        sets: _requireInt(json, 'sets'),
        repsMin: _requireInt(json, 'reps_min'),
        repsMax: _requireInt(json, 'reps_max'),
        targetRpe: _requireDouble(json, 'target_rpe'),
        targetRir: _optionalInt(json, 'target_rir'),
      );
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

  static TimeIntervalPrescription fromJson(Map<String, Object?> json) =>
      TimeIntervalPrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        rounds: _requireInt(json, 'rounds'),
        workSeconds: _requireInt(json, 'work_sec'),
        restSeconds: _requireInt(json, 'rest_sec'),
        targetCalories: _optionalInt(json, 'target_calories'),
        targetWatts: _optionalInt(json, 'target_watts'),
      );
}

final class DistancePacePrescription extends Prescription {
  const DistancePacePrescription({
    required this.intervals,
    required this.distanceMeters,
    this.targetPaceSecPer500m,
    super.schemaVersion,
  }) : assert(intervals > 0 && distanceMeters > 0);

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

  static DistancePacePrescription fromJson(Map<String, Object?> json) =>
      DistancePacePrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        intervals: _requireInt(json, 'intervals'),
        distanceMeters: _requireDouble(json, 'distance_m'),
        targetPaceSecPer500m: _optionalDouble(json, 'target_pace_sec_500m'),
      );
}

final class HoldBreathPrescription extends Prescription {
  const HoldBreathPrescription({
    required this.sets,
    required this.holdSeconds,
    this.unilateral = false,
    this.breathCadence,
    super.schemaVersion,
  }) : assert(sets > 0 && holdSeconds > 0);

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

  static HoldBreathPrescription fromJson(Map<String, Object?> json) =>
      HoldBreathPrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        sets: _requireInt(json, 'sets'),
        holdSeconds: _requireInt(json, 'hold_sec'),
        unilateral: json['unilateral'] == true,
        breathCadence: json['breath_cadence'] as String?,
      );
}

final class DrillQualityPrescription extends Prescription {
  const DrillQualityPrescription({
    required this.sets,
    required this.attemptsPerSet,
    required this.focusCue,
    super.schemaVersion,
  }) : assert(sets > 0 && attemptsPerSet > 0);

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

  static DrillQualityPrescription fromJson(Map<String, Object?> json) =>
      DrillQualityPrescription(
        schemaVersion: _requireInt(json, 'schema_v'),
        sets: _requireInt(json, 'sets'),
        attemptsPerSet: _requireInt(json, 'attempts_per_set'),
        focusCue: (json['focus_cue'] as String?) ?? '',
      );
}

int _requireInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is num) return value.toInt();
  throw FormatException('Missing or invalid int key "$key"');
}

int? _optionalInt(Map<String, Object?> json, String key) {
  final value = json[key];
  return value is num ? value.toInt() : null;
}

double _requireDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('Missing or invalid double key "$key"');
}

double? _optionalDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  return value is num ? value.toDouble() : null;
}
