import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';

/// Resolves localized strings safely even if a widget test omits delegates.
AltisLocalizations coachL10n(BuildContext context) =>
    AltisLocalizations.of(context) ??
    lookupAltisLocalizations(const Locale('en'));

/// Returns the active authenticated [ClubSessionContext], or `null` when signed out.
ClubSessionContext? currentClubSession() =>
    switch (coachDi<AuthSessionController>().currentState) {
      AuthAuthenticated(:final context) => context,
      _ => null,
    };

String roleLabel(AltisLocalizations l10n, ClubRole role) => switch (role) {
  ClubRole.clubOwner => l10n.roleClubOwner,
  ClubRole.headCoach => l10n.roleHeadCoach,
  ClubRole.groupCoach => l10n.roleGroupCoach,
  ClubRole.athlete => l10n.roleAthlete,
};

String programStatusLabel(AltisLocalizations l10n, ProgramStatus status) =>
    switch (status) {
      ProgramStatus.draft => l10n.programStatusDraft,
      ProgramStatus.published => l10n.programStatusPublished,
      ProgramStatus.archived => l10n.programStatusArchived,
    };

String prescriptionTypeLabel(AltisLocalizations l10n, PrescriptionType type) =>
    switch (type) {
      PrescriptionType.loadReps => l10n.prescriptionLoadReps,
      PrescriptionType.pct1rm => l10n.prescriptionPct1Rm,
      PrescriptionType.rpeRir => l10n.prescriptionRpeRir,
      PrescriptionType.timeInterval => l10n.prescriptionTimeInterval,
      PrescriptionType.distancePace => l10n.prescriptionDistancePace,
      PrescriptionType.holdBreath => l10n.prescriptionHoldBreath,
      PrescriptionType.drillQuality => l10n.prescriptionDrillQuality,
    };

String dayShortLabel(AltisLocalizations l10n, int dayOfWeek) =>
    switch (dayOfWeek) {
      1 => l10n.weekDayShortMon,
      2 => l10n.weekDayShortTue,
      3 => l10n.weekDayShortWed,
      4 => l10n.weekDayShortThu,
      5 => l10n.weekDayShortFri,
      6 => l10n.weekDayShortSat,
      _ => l10n.weekDayShortSun,
    };

String formatTimerSummary(AltisLocalizations l10n, BlockTimerConfig? timer) {
  if (timer == null) return '';
  return switch (timer) {
    RestCountdownTimer(:final restSeconds) =>
      '${l10n.timerLabelRest} ${restSeconds}s',
    EmomTimer(:final intervalSeconds, :final rounds) =>
      '${l10n.timerLabelEmom} ${intervalSeconds}s × $rounds',
    AmrapTimer(:final durationSeconds) =>
      '${l10n.timerLabelAmrap} ${_formatMmSs(durationSeconds)}',
    ForTimeTimer(:final timeCapSeconds) =>
      '${l10n.timerLabelForTime} ${_formatMmSs(timeCapSeconds)}',
    IntervalTimer(:final workSeconds, :final restSeconds, :final rounds) =>
      '${l10n.timerLabelInterval} $rounds × ${workSeconds}s/${restSeconds}s',
  };
}

String formatPrescriptionSummary(
  Prescription prescription, {
  double? computedTargetLoad,
  WeightUnit? loadUnit,
}) {
  final loadSuffix = (computedTargetLoad != null && loadUnit != null)
      ? ' • ${_formatDecimal(computedTargetLoad)} ${loadUnit.wireValue}'
      : '';
  return switch (prescription) {
    LoadRepsPrescription(
      :final sets,
      :final repsMin,
      :final repsMax,
      :final targetLoad,
      :final unit,
    ) =>
      () {
        final reps = _formatRepRange(repsMin, repsMax);
        final resolved = computedTargetLoad ?? targetLoad;
        final activeUnit = loadUnit ?? unit;
        final load = resolved == null
            ? ''
            : ' @ ${_formatDecimal(resolved)} ${activeUnit.wireValue}';
        return '$sets × $reps$load';
      }(),
    Pct1RmPrescription(
      :final sets,
      :final repsMin,
      :final repsMax,
      :final pct1rm,
      :final targetRpe,
    ) =>
      () {
        final pct = (pct1rm * 100).round();
        final rpe = targetRpe == null
            ? ''
            : ' • RPE ${_formatDecimal(targetRpe)}';
        return '$sets × ${_formatRepRange(repsMin, repsMax)} @ $pct%$rpe$loadSuffix';
      }(),
    RpeRirPrescription(
      :final sets,
      :final repsMin,
      :final repsMax,
      :final targetRpe,
      :final targetRir,
    ) =>
      () {
        final rir = targetRir == null ? '' : ' / RIR $targetRir';
        return '$sets × ${_formatRepRange(repsMin, repsMax)} @ RPE ${_formatDecimal(targetRpe)}$rir';
      }(),
    TimeIntervalPrescription(
      :final rounds,
      :final workSeconds,
      :final restSeconds,
      :final targetCalories,
      :final targetWatts,
    ) =>
      () {
        final cal = targetCalories == null ? '' : ' • $targetCalories cal';
        final watts = targetWatts == null ? '' : ' • ${targetWatts}W';
        return '$rounds × ${workSeconds}s/${restSeconds}s$cal$watts';
      }(),
    DistancePacePrescription(
      :final intervals,
      :final distanceMeters,
      :final targetPaceSecPer500m,
    ) =>
      () {
        final pace = targetPaceSecPer500m == null
            ? ''
            : ' @ ${_formatMmSs(targetPaceSecPer500m.round())}/500m';
        return '$intervals × ${_formatDecimal(distanceMeters)}m$pace';
      }(),
    HoldBreathPrescription(
      :final sets,
      :final holdSeconds,
      :final unilateral,
      :final breathCadence,
    ) =>
      () {
        final side = unilateral ? '/side' : '';
        final cadence = breathCadence == null ? '' : ' • $breathCadence';
        return '$sets × ${holdSeconds}s$side$cadence';
      }(),
    DrillQualityPrescription(
      :final sets,
      :final attemptsPerSet,
      :final focusCue,
    ) =>
      focusCue.isEmpty
          ? '$sets × $attemptsPerSet'
          : '$sets × $attemptsPerSet • $focusCue',
  };
}

String formatDecimal(double value) => _formatDecimal(value);

String _formatRepRange(int min, int max) => min == max ? '$min' : '$min–$max';

String _formatDecimal(double value) {
  if (value == value.truncateToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1);
}

String _formatMmSs(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
