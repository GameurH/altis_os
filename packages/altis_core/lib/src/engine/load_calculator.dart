import 'dart:math';

import '../domain/enums.dart';

/// Pure-Dart load calculation utilities for relative (`%1RM`) prescriptions and e1RM estimates.
abstract final class LoadCalculator {
  /// Matches Postgres `program_weeks.deload_factor` upper bound (`<= 1.50`).
  static const double maxDeloadFactor = 1.50;

  /// Rounds a positive raw load to the nearest club plate increment, never rounding down to `0.0`.
  static double roundToIncrement({
    required double rawLoad,
    required double increment,
  }) {
    if (!rawLoad.isFinite || rawLoad <= 0) {
      throw ArgumentError.value(
        rawLoad,
        'rawLoad',
        'Must be finite and strictly positive',
      );
    }
    if (!increment.isFinite || increment <= 0) {
      throw ArgumentError.value(
        increment,
        'increment',
        'Must be finite and strictly positive',
      );
    }
    return max(increment, (rawLoad / increment).round() * increment);
  }

  /// Validates deload factor against Postgres constraints (`0 < deloadFactor <= 1.50`).
  static void validateDeloadFactor(double deloadFactor) {
    if (!deloadFactor.isFinite ||
        deloadFactor <= 0 ||
        deloadFactor > maxDeloadFactor) {
      throw ArgumentError.value(
        deloadFactor,
        'deloadFactor',
        'Must be finite and in (0, $maxDeloadFactor]',
      );
    }
  }

  /// Calculates target load rounded to the nearest club plate increment (default 2.5kg / 5lb),
  /// clamped at minimum one plate increment so weighted sets never round to `0.0`.
  static double targetLoadFromPct1Rm({
    required double oneRepMax,
    required double pct1rm,
    required WeightUnit unit,
    double? roundingIncrement,
    double deloadFactor = 1.0,
  }) {
    if (!oneRepMax.isFinite || oneRepMax <= 0) {
      throw ArgumentError.value(
        oneRepMax,
        'oneRepMax',
        'Must be finite and strictly positive',
      );
    }
    if (!pct1rm.isFinite || pct1rm <= 0 || pct1rm > 1.25) {
      throw ArgumentError.value(
        pct1rm,
        'pct1rm',
        'Must be finite and in (0, 1.25]',
      );
    }
    validateDeloadFactor(deloadFactor);
    final step = roundingIncrement ?? unit.defaultRoundingIncrement;
    return roundToIncrement(
      rawLoad: oneRepMax * pct1rm * deloadFactor,
      increment: step,
    );
  }

  /// Epley estimated 1RM for reps in [1..12].
  static double estimateOneRepMax({required double load, required int reps}) {
    if (!load.isFinite || load <= 0) {
      throw ArgumentError.value(
        load,
        'load',
        'Must be finite and strictly positive',
      );
    }
    if (reps < 1 || reps > 12) {
      throw ArgumentError.value(reps, 'reps', 'Epley e1RM requires reps 1..12');
    }
    if (reps == 1) return load;
    return load * (1 + reps / 30.0);
  }
}
