import '../domain/enums.dart';

/// Pure-Dart load calculation utilities for relative (`%1RM`) prescriptions and e1RM estimates.
abstract final class LoadCalculator {
  /// Calculates target load rounded to the nearest club plate increment (default 2.5kg / 5lb).
  static double targetLoadFromPct1Rm({
    required double oneRepMax,
    required double pct1rm,
    required WeightUnit unit,
    double? roundingIncrement,
    double deloadFactor = 1.0,
  }) {
    if (oneRepMax <= 0 || pct1rm <= 0 || deloadFactor <= 0) {
      throw ArgumentError('Inputs must be strictly positive.');
    }
    final step = roundingIncrement ?? unit.defaultRoundingIncrement;
    final raw = oneRepMax * pct1rm * deloadFactor;
    return (raw / step).round() * step;
  }

  /// Epley estimated 1RM for reps in [1..12].
  static double estimateOneRepMax({required double load, required int reps}) {
    if (load <= 0 || reps <= 0) {
      throw ArgumentError('Load and reps must be strictly positive.');
    }
    if (reps == 1) return load;
    return load * (1 + reps / 30.0);
  }
}
