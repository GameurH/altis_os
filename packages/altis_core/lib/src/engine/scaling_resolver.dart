import 'package:meta/meta.dart';

import '../domain/entities.dart';
import '../domain/enums.dart';
import 'load_calculator.dart';
import 'prescription.dart';
import 'timer_config.dart';

/// Resolved block item after applying `scaling_variants` for an athlete's `ScalingTier`
/// and computing auto-scaled load targets from `athlete_benchmarks` and `deload_factor`.
@immutable
final class ResolvedBlockItem {
  const ResolvedBlockItem({
    required this.source,
    required this.appliedTier,
    required this.wasScaled,
    required this.effectiveExerciseId,
    required this.effectivePrescription,
    required this.effectiveRestSeconds,
    required this.effectiveTempo,
    required this.computedTargetLoad,
    required this.effectiveLoadUnit,
    required this.requiresBenchmarkForAutoLoad,
  });

  final BlockItem source;
  final ScalingTier appliedTier;
  final bool wasScaled;
  final String effectiveExerciseId;
  final Prescription effectivePrescription;
  final int? effectiveRestSeconds;
  final String? effectiveTempo;
  final double? computedTargetLoad;

  /// Explicit unit matching [computedTargetLoad] so `kg` vs `lb` is never ambiguous on the gym floor.
  final WeightUnit? effectiveLoadUnit;
  final bool requiresBenchmarkForAutoLoad;
}

/// Resolved workout block after applying tier `scaling_overrides` and resolving all child items.
@immutable
final class ResolvedWorkoutBlock {
  const ResolvedWorkoutBlock({
    required this.source,
    required this.appliedTier,
    required this.effectiveTimerConfig,
    required this.effectiveNotes,
    required this.items,
  });

  final WorkoutBlock source;
  final ScalingTier appliedTier;
  final BlockTimerConfig? effectiveTimerConfig;
  final String effectiveNotes;
  final List<ResolvedBlockItem> items;
}

/// Resolved daily session ready for offline gym-floor execution or Coach Studio preview.
@immutable
final class ResolvedWorkoutTemplate {
  const ResolvedWorkoutTemplate({
    required this.source,
    required this.appliedTier,
    required this.deloadFactor,
    required this.requiresNonMedicalBoundary,
    required this.blocks,
  });

  final WorkoutTemplate source;
  final ScalingTier appliedTier;
  final double deloadFactor;
  final bool requiresNonMedicalBoundary;
  final List<ResolvedWorkoutBlock> blocks;
}

/// Pure-Dart polymorphic tier scaling & relative load resolver.
/// Supports both field-level patches (e.g., scaling EMOM target calories) and
/// cross-type prescription switches (e.g., `pct_1rm` -> `rpe_rir` for `foundations`).
abstract final class ScalingResolver {
  /// Resolves [base] with an optional [override] while strictly validating `schema_v`
  /// and target-type key allow-lists (invoked eagerly by `BlockItem.fromJson` as well).
  static Prescription resolvePrescription({
    required Prescription base,
    required TierScalingOverride? override,
  }) {
    if (override == null) return base;
    if (override.schemaVersion != 1) {
      throw FormatException(
        'Unsupported scaling_variants schema_v: ${override.schemaVersion}',
      );
    }
    if (override.prescriptionType == null &&
        override.prescriptionPatch.isEmpty) {
      return base;
    }

    if (override.prescriptionType != null &&
        override.prescriptionType != base.type) {
      final replacementPayload = <String, Object?>{
        'schema_v': override.schemaVersion,
        ...override.prescriptionPatch,
      };
      return Prescription.fromJson(
        override.prescriptionType!,
        replacementPayload,
      );
    }

    final merged = <String, Object?>{
      ...base.toJson(),
      ...override.prescriptionPatch,
      'schema_v': override.schemaVersion,
    };
    return Prescription.fromJson(base.type, merged);
  }

  static ResolvedBlockItem resolveItem({
    required BlockItem item,
    required ScalingTier tier,
    required WeightUnit unit,
    double? athleteOneRepMax,
    double? roundingIncrement,
    double deloadFactor = 1.0,
  }) {
    LoadCalculator.validateDeloadFactor(deloadFactor);
    _validateOptionalRoundingIncrement(roundingIncrement);
    _validateOptionalBenchmark(athleteOneRepMax);

    final override = item.scalingVariants[tier];
    final effectiveExerciseId = override?.exerciseId ?? item.exerciseId;
    final effectiveRestSeconds = override?.restSeconds ?? item.restSeconds;
    final effectiveTempo = override?.tempo ?? item.tempo;
    final effectivePrescription = resolvePrescription(
      base: item.prescription,
      override: override,
    );

    double? computedTargetLoad;
    WeightUnit? effectiveLoadUnit;
    var requiresBenchmark = false;

    switch (effectivePrescription) {
      case Pct1RmPrescription(:final pct1rm):
        if (athleteOneRepMax != null) {
          computedTargetLoad = LoadCalculator.targetLoadFromPct1Rm(
            oneRepMax: athleteOneRepMax,
            pct1rm: pct1rm,
            unit: unit,
            roundingIncrement: roundingIncrement,
            deloadFactor: deloadFactor,
          );
          effectiveLoadUnit = unit;
        } else {
          requiresBenchmark = true;
        }
      case LoadRepsPrescription(:final targetLoad, unit: final rxUnit):
        if (targetLoad != null) {
          // Only apply caller's roundingIncrement when caller unit matches prescription unit.
          final step = rxUnit == unit
              ? (roundingIncrement ?? rxUnit.defaultRoundingIncrement)
              : rxUnit.defaultRoundingIncrement;
          computedTargetLoad = LoadCalculator.roundToIncrement(
            rawLoad: targetLoad * deloadFactor,
            increment: step,
          );
          effectiveLoadUnit = rxUnit;
        }
      case RpeRirPrescription():
      case TimeIntervalPrescription():
      case DistancePacePrescription():
      case HoldBreathPrescription():
      case DrillQualityPrescription():
        break;
    }

    return ResolvedBlockItem(
      source: item,
      appliedTier: tier,
      wasScaled: override != null,
      effectiveExerciseId: effectiveExerciseId,
      effectivePrescription: effectivePrescription,
      effectiveRestSeconds: effectiveRestSeconds,
      effectiveTempo: effectiveTempo,
      computedTargetLoad: computedTargetLoad,
      effectiveLoadUnit: effectiveLoadUnit,
      requiresBenchmarkForAutoLoad: requiresBenchmark,
    );
  }

  static ResolvedWorkoutBlock resolveBlock({
    required WorkoutBlock block,
    required ScalingTier tier,
    required WeightUnit unit,
    Map<String, double> oneRepMaxByExerciseId = const <String, double>{},
    double? roundingIncrement,
    double deloadFactor = 1.0,
  }) {
    LoadCalculator.validateDeloadFactor(deloadFactor);
    _validateOptionalRoundingIncrement(roundingIncrement);

    final blockOverride = block.scalingOverrides[tier];
    final orderedItems = [...block.items]
      ..sort((a, b) => a.position.compareTo(b.position));

    final resolvedItems = orderedItems
        .map((item) {
          final effectiveExerciseId =
              item.scalingVariants[tier]?.exerciseId ?? item.exerciseId;
          return resolveItem(
            item: item,
            tier: tier,
            unit: unit,
            athleteOneRepMax: oneRepMaxByExerciseId[effectiveExerciseId],
            roundingIncrement: roundingIncrement,
            deloadFactor: deloadFactor,
          );
        })
        .toList(growable: false);

    return ResolvedWorkoutBlock(
      source: block,
      appliedTier: tier,
      effectiveTimerConfig: blockOverride?.timerConfig ?? block.timerConfig,
      effectiveNotes: blockOverride?.notes ?? block.notes,
      items: List<ResolvedBlockItem>.unmodifiable(resolvedItems),
    );
  }

  static ResolvedWorkoutTemplate resolveTemplate({
    required WorkoutTemplate template,
    required ScalingTier tier,
    required WeightUnit unit,
    Map<String, double> oneRepMaxByExerciseId = const <String, double>{},
    double? roundingIncrement,
    double deloadFactor = 1.0,
  }) {
    LoadCalculator.validateDeloadFactor(deloadFactor);
    _validateOptionalRoundingIncrement(roundingIncrement);

    final orderedBlocks = [...template.blocks]
      ..sort((a, b) => a.position.compareTo(b.position));

    final resolvedBlocks = orderedBlocks
        .map(
          (block) => resolveBlock(
            block: block,
            tier: tier,
            unit: unit,
            oneRepMaxByExerciseId: oneRepMaxByExerciseId,
            roundingIncrement: roundingIncrement,
            deloadFactor: deloadFactor,
          ),
        )
        .toList(growable: false);

    final requiresNonMedical =
        template.requiresNonMedicalBoundary ||
        resolvedBlocks.any(
          (b) => b.items.any(
            (i) => i.effectivePrescription is HoldBreathPrescription,
          ),
        );

    return ResolvedWorkoutTemplate(
      source: template,
      appliedTier: tier,
      deloadFactor: deloadFactor,
      requiresNonMedicalBoundary: requiresNonMedical,
      blocks: List<ResolvedWorkoutBlock>.unmodifiable(resolvedBlocks),
    );
  }

  static void _validateOptionalRoundingIncrement(double? roundingIncrement) {
    if (roundingIncrement != null &&
        (!roundingIncrement.isFinite || roundingIncrement <= 0)) {
      throw ArgumentError.value(
        roundingIncrement,
        'roundingIncrement',
        'Must be finite and strictly positive',
      );
    }
  }

  static void _validateOptionalBenchmark(double? athleteOneRepMax) {
    if (athleteOneRepMax != null &&
        (!athleteOneRepMax.isFinite || athleteOneRepMax <= 0)) {
      throw ArgumentError.value(
        athleteOneRepMax,
        'athleteOneRepMax',
        'Must be finite and strictly positive when provided',
      );
    }
  }
}
